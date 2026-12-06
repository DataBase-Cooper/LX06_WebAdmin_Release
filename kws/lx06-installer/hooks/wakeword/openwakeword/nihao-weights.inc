/* Fixed QSmartAssistant size_small conv-attention classifier, batch size 1.
 * Features are time-major. Packed matrix rows use the existing vector dot. */
enum { NH_TIMES=16, NH_CHANNELS=32, NH_GROUPS=4, NH_HEAD_WIDTH=8 };
struct nh_conv {
    const weight_t *weight;
    const float *bias, *gain, *offset;
};
struct nh_model {
    struct nh_conv conv[2];
    const weight_t *qkv, *project, *out;
    const float *qkv_bias, *project_bias, *norm_gain, *norm_offset, *out_bias;
};

static void nh_load(struct nh_model *model, struct weights *w)
{
    for (unsigned i=0; i<2; ++i) {
        unsigned inputs=i ? NH_CHANNELS : EMB;
        struct nh_conv *layer=&model->conv[i];
        layer->weight=take_matrix(w,NH_CHANNELS*3*inputs);
        layer->bias=take(w,NH_CHANNELS);
        layer->gain=take(w,NH_CHANNELS*NH_TIMES);
        layer->offset=take(w,NH_CHANNELS*NH_TIMES);
    }
    model->qkv=take_matrix(w,3*NH_CHANNELS*NH_CHANNELS);
    model->qkv_bias=take(w,3*NH_CHANNELS);
    model->project=take_matrix(w,NH_CHANNELS*NH_CHANNELS);
    model->project_bias=take(w,NH_CHANNELS);
    model->norm_gain=take(w,NH_CHANNELS);
    model->norm_offset=take(w,NH_CHANNELS);
    model->out=take_matrix(w,NH_CHANNELS);
    model->out_bias=take(w,1);
}
