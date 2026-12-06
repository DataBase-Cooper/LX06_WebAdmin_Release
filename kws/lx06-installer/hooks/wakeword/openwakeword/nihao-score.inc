static void nh_convolve(const struct nh_conv *model, const float *x, unsigned inputs,
                        float y[NH_TIMES][NH_CHANNELS])
{
    float mean=0.f, var=0.f;
    for (unsigned t=0; t<NH_TIMES; ++t) {
        for (unsigned c=0; c<NH_CHANNELS; ++c) {
            const weight_t *weights=model->weight+c*inputs*3;
            float v=model->bias[c]+dot(weights+inputs,x+t*inputs,inputs);
            if (t>0) v+=dot(weights,x+(t-1)*inputs,inputs);
            if (t+1<NH_TIMES) v+=dot(weights+2*inputs,x+(t+1)*inputs,inputs);
            y[t][c]=v;
            mean+=v;
        }
    }
    mean/=(NH_TIMES*NH_CHANNELS);
    for (unsigned t=0; t<NH_TIMES; ++t)
        for (unsigned c=0; c<NH_CHANNELS; ++c) {
            float v=y[t][c]-mean;
            var+=v*v;
        }

    float scale=1.f/sqrtf(var/(NH_TIMES*NH_CHANNELS)+1e-5f);
    for (unsigned t=0; t<NH_TIMES; ++t)
        for (unsigned c=0; c<NH_CHANNELS; ++c) {
            unsigned param=t*NH_CHANNELS+c;
            float v=(y[t][c]-mean)*scale*model->gain[param]+model->offset[param];
            y[t][c]=fmaxf(v,0.f);
        }
}

static void nh_attention(const float qkv[NH_TIMES][3*NH_CHANNELS], unsigned t,
                         float out[NH_CHANNELS])
{
    for (unsigned h=0; h<NH_GROUPS; ++h) {
        unsigned offset=h*NH_HEAD_WIDTH;
        const float *q=qkv[t]+offset;
        float logits[NH_TIMES], peak=-INFINITY;
        for (unsigned i=0; i<NH_TIMES; ++i) {
            const float *k=qkv[i]+NH_CHANNELS+offset;
            float value=0.f;
            for (unsigned c=0; c<NH_HEAD_WIDTH; ++c) value+=q[c]*k[c];
            logits[i]=value*0.3535533905932738f;
            peak=fmaxf(peak,logits[i]);
        }
        float sum=0.f;
        for (unsigned i=0; i<NH_TIMES; ++i) {
            logits[i]=expf(logits[i]-peak);
            sum+=logits[i];
        }
        for (unsigned c=0; c<NH_HEAD_WIDTH; ++c) {
            float value=0.f;
            for (unsigned i=0; i<NH_TIMES; ++i)
                value+=logits[i]*qkv[i][2*NH_CHANNELS+offset+c];
            out[offset+c]=value/sum;
        }
    }
}

static float nh_score(const struct nh_model *model, const float *features)
{
    float a[NH_TIMES][NH_CHANNELS], b[NH_TIMES][NH_CHANNELS];
    float qkv[NH_TIMES][3*NH_CHANNELS], x[NH_CHANNELS], pooled[NH_CHANNELS]={0};
    nh_convolve(&model->conv[0],features,EMB,a);
    nh_convolve(&model->conv[1],&a[0][0],NH_CHANNELS,b);
    for (unsigned t=0; t<NH_TIMES; ++t)
        for (unsigned c=0; c<3*NH_CHANNELS; ++c)
            qkv[t][c]=model->qkv_bias[c]+dot(model->qkv+c*NH_CHANNELS,b[t],NH_CHANNELS);

    for (unsigned t=0; t<NH_TIMES; ++t) {
        nh_attention(qkv,t,x);
        float mean=0.f, var=0.f;
        for (unsigned c=0; c<NH_CHANNELS; ++c) {
            a[t][c]=b[t][c]+model->project_bias[c]+dot(model->project+c*NH_CHANNELS,x,NH_CHANNELS);
            mean+=a[t][c];
        }
        mean/=NH_CHANNELS;
        for (unsigned c=0; c<NH_CHANNELS; ++c) {
            float v=a[t][c]-mean;
            var+=v*v;
        }
        float scale=1.f/sqrtf(var/NH_CHANNELS+1e-5f);
        for (unsigned c=0; c<NH_CHANNELS; ++c)
            pooled[c]+=(a[t][c]-mean)*scale*model->norm_gain[c]+model->norm_offset[c];
    }
    return 1.f/(1.f+expf(-(*model->out_bias+dot(model->out,pooled,NH_CHANNELS)/NH_TIMES)));
}
