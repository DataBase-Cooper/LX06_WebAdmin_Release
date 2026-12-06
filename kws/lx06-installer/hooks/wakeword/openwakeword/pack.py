"""Pack the pinned official openWakeWord v0.5.1 graph constants for LX06."""
import argparse
import hashlib
from pathlib import Path

import numpy as np
import onnx
from onnx import numpy_helper


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def load(root, stem, expected):
    path = root / (stem + ".onnx")
    if digest(path) != expected:
        raise ValueError(f"Unexpected official model bytes: {path.name}")
    graph = onnx.load(path).graph
    return graph, {item.name: numpy_helper.to_array(item) for item in graph.initializer}


def write_nihao(path, matrix, write):
    if digest(path) != "fe1f90f2c8994de7f5e17252f5006ded7b38cb7a653e7c97cd04699eb44502ea":
        raise ValueError("Unexpected QSmartAssistant small model bytes")
    graph = onnx.load(path).graph
    w = {item.name: numpy_helper.to_array(item) for item in graph.initializer}
    for conv, norm in ((0, 1), (3, 4)):
        conv, norm = f"classifier.conv.{conv}", f"classifier.conv.{norm}"
        matrix(w[conv + ".weight"].transpose(0, 2, 1))
        write(w[conv + ".bias"])
        write(w[norm + ".weight"].T)
        write(w[norm + ".bias"].T)
    matrix(w["val_6"].T)
    write(w["classifier.attention.in_proj_bias"])
    matrix(w["classifier.attention.out_proj.weight"])
    write(w["classifier.attention.out_proj.bias"])
    write(w["classifier.attn_norm.weight"])
    write(w["classifier.attn_norm.bias"])
    matrix(w["classifier.head.0.weight"])
    write(w["classifier.head.0.bias"])


def write_weights(output, root, half=False, nihao=None, shadow=False, compact_extended=False, two_chinese=False):
    specs = (("melspectrogram", "ba2b0e0f8b7b875369a2c89cb13360ff53bac436f2895cced9f479fa65eb176f"), ("embedding_model", "70d164290c1d095d1d4ee149bc5e00543250a7316b59f31d056cff7bd3075c1f"),
             ("alexa_v0.1", "6ff566a01d12670e8d9e3c59da32651db1575d17272a601b7f8a39283dfbae3e"), ("hey_jarvis_v0.1", "94a13cfe60075b132f6a472e7e462e8123ee70861bc3fb58434a73712ee0d2cb"),
             ("hey_mycroft_v0.1", "c2a311e8fa1338de89c31b3b46dc4dffd4af2f9a8d6ddead48893c2d301b1f18"), ("hey_rhasspy_v0.1", "5a9b3ed3be2910e35780e097905aa9f35a9c10038df47914cf2b3ec4d670f6ea"))

    def write(array):
        output.write(np.asarray(array, dtype="<f4").tobytes(order="C"))

    def matrix(array):
        assert array.size % 2 == 0
        output.write(np.asarray(array, dtype="<f2" if half else "<f4").tobytes(order="C"))

    if nihao and not half:
        raise ValueError("The Chinese classifier uses the compact weight format")
    if shadow and not nihao:
        raise ValueError("Shadow classifier requires a Chinese model")
    if (compact_extended or two_chinese) and (not half or not nihao or shadow):
        raise ValueError("The compact extended payload needs the half-precision Chinese classifier")
    if two_chinese:
        output.write(b"LX06OWW6")
    elif compact_extended:
        output.write(b"LX06OWW5")
    else:
        output.write(b"LX06OWW4" if shadow else b"LX06OWW3" if nihao else b"LX06OWW2" if half else b"LX06OWW1")
    _, mel = load(root, *specs[0])
    write(mel["0.stft.conv_real.weight"][0, 0])
    write(mel["1.melW"])
    graph, embed = load(root, *specs[1])
    filters = [node for node in graph.node if node.op_type == "Conv"]
    for node in filters:
        weight = embed[node.input[1]]
        # Block the output channels in groups of 8 for the NEON kernel.
        out_ch, in_ch, height, width = weight.shape
        matrix(weight.reshape(out_ch//8, 8, in_ch, height, width).transpose(0, 3, 4, 2, 1))
        write(embed[node.input[2]] if len(node.input) == 3 else np.zeros(out_ch))
    write(embed["const_fold_opt__287"])
    if nihao and not shadow:
        write_nihao(nihao, matrix, write)
    first_head = 3 if nihao and not shadow else 2
    last_head = first_head if two_chinese else 4 if compact_extended else len(specs)
    for stem, checksum in specs[first_head:last_head]:
        _, weights = load(root, stem, checksum)
        prefixes = ("model.", "verifier_model.") if stem == "hey_jarvis_v0.1" else ("",)
        for prefix in prefixes:
            sizes = (1, 3, 5) if stem == "alexa_v0.1" else (1, 4, 7)
            for number in sizes:
                key = prefix + str(number)
                matrix(weights[key + ".weight"])
                write(weights[key + ".bias"])
                if stem != "alexa_v0.1" and number != sizes[-1]:
                    key = prefix + str(number + 1)
                    write(weights[key + ".weight"])
                    write(weights[key + ".bias"])
        if shadow and stem == "alexa_v0.1":
            write_nihao(nihao, matrix, write)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("models", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--half", action="store_true")
    parser.add_argument("--nihao", type=Path)
    parser.add_argument("--shadow", action="store_true")
    catalogue = parser.add_mutually_exclusive_group()
    catalogue.add_argument("--compact-extended", action="store_true")
    catalogue.add_argument("--two-chinese", action="store_true")
    args = parser.parse_args()
    with args.output.open("wb") as output:
        write_weights(output, args.models, args.half, args.nihao, args.shadow, args.compact_extended, args.two_chinese)


if __name__ == "__main__":
    main()
