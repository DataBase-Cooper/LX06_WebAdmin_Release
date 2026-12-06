"""Convert two 64-unit openWakeWord classifier heads to the LX06 ROM format."""

import argparse
import hashlib
from pathlib import Path

import numpy as np
import onnx
from onnx import numpy_helper


PROFILES = {
    "grok": {
        "dfad7acd64c72e38ec26e27508954d27a974c1952e56935a5b1c3733b2259664",
        "5388091add66d78fc72a97ca892b2fb8a9010a0b921285f683ed09b923113412",
        "31d56f74d6d5aa4ed7c8a904fa06d94d5e3657e0a57ad858b41bf4ef7b9738d5",
    },
    "haibao": {"3a380d7c09f391bd040d06fb0d51d4f297113406deb064318fda8a28fa65da96"},
}
LAYERS = (
    ("layer1", "layernorm1", 1536, 64),
    ("blocks.0.fcn_layer", "blocks.0.layer_norm", 64, 64),
    ("last_layer", None, 64, 1),
)


def model_layers(path, profile):
    if hashlib.sha256(path.read_bytes()).hexdigest() not in PROFILES[profile]:
        raise ValueError(f"Unexpected {profile} model bytes: {path.name}")
    yield from dense_layers(onnx.load(path).graph,64)


def dense_layers(graph, hidden, component=""):
    values = {item.name: numpy_helper.to_array(item) for item in graph.initializer}
    for layer, normalization, inputs, outputs in LAYERS:
        prefix=component+layer
        norm=component+normalization if normalization else None
        inputs=hidden if inputs==64 else inputs
        outputs=hidden if outputs==64 else outputs
        shapes = [(prefix + ".weight", (outputs, inputs)), (prefix + ".bias", (outputs,))]
        if norm:
            shapes.extend(((norm + ".weight", (outputs,)), (norm + ".bias", (outputs,))))
        arrays = []
        for name, shape in shapes:
            value = values[name]
            if value.shape != shape or not np.isfinite(value).all():
                raise ValueError(f"Invalid model array: {name}")
            arrays.append(value)
        yield arrays


def write_head(output, layers):
    for weight, *vectors in layers:
        output.write(weight.astype("<f2").tobytes())
        for vector in vectors:
            output.write(vector.astype("<f4").tobytes())


def write_weights(output, grok, haibao):
    output.write(b"LX06OWE7" if grok is None else b"LX06OWE1")
    if grok is not None:
        write_head(output, model_layers(grok, "grok"))
    write_head(output, model_layers(haibao, "haibao"))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--grok", type=Path, required=True)
    parser.add_argument("--haibao", type=Path, required=True)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    with args.output.open("wb") as output:
        write_weights(output, args.grok, args.haibao)


if __name__ == "__main__":
    main()
