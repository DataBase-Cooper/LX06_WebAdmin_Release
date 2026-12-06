"""Pack the additional LX06 classifiers without an ONNX runtime on the device."""
import argparse
import hashlib
from pathlib import Path
import runpy

import onnx

SPEC = {
    "nova": (64, {"b63cdb34645cfc36e78d25f0d4efef07adb0905cc32486f38c461b8b0424cb9d"}),
    "tars": (32, {"2e0bf7b41b5a33c6c417cf9b6db73e16be2420e6cb37c26437679cdcbc088cd8",
                  "b8d3d4e33905d02ac9bdc7374ad4922eafae79832b6382be92068194b3aa14b1"}),
    "guanjia": (64, {"5edd3840026f8d7ada02a3a3cdf37bb900aed409a170828932663400ac1910e4"}),
}


def write_weights(output, paths, two_chinese=False):
    packer = runpy.run_path(str(Path(__file__).with_name("pack-extra.py")))
    dense_layers, write_head = packer["dense_layers"], packer["write_head"]
    output.write(b"LX06OWE8" if two_chinese else b"LX06OWE6")
    names = ("guanjia",) if two_chinese else SPEC
    for name in names:
        width, allowed = SPEC[name]
        data=paths[name].read_bytes()
        if hashlib.sha256(data).hexdigest() not in allowed:
            raise ValueError(f"Unexpected {name} model bytes")
        graph=onnx.load_from_string(data).graph
        dims=[v.dim_value for v in graph.input[0].type.tensor_type.shape.dim]
        if len(dims)!=3 or dims[1:]!=[16,96]:
            raise ValueError(f"Unsupported {name} embedding shape: {dims}")
        write_head(output,dense_layers(graph,width))


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--two-chinese", action="store_true")
    for name in SPEC:
        parser.add_argument(f"--{name}", required=name == "guanjia", type=Path)
    parser.add_argument("output",type=Path)
    args=parser.parse_args()
    if not args.two_chinese and (args.nova is None or args.tars is None):
        parser.error("--nova and --tars are required for the extended catalogue")
    with args.output.open("wb") as output:
        write_weights(output, vars(args), args.two_chinese)


if __name__ == "__main__":
    main()

