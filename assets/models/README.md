# Detection model

The app needs `paddy_disease.onnx` in this folder. It is not in git because
this repository is public. Get it from the project's files
(`phone-model/padizdoctor_detect_768_fp16.onnx`) and rename it.

To make it again from the trained `.pt` file: export to ONNX with
`imgsz=768` and `opset=17`, then convert to 16-bit with
`onnxconverter_common.float16` using `keep_io_types=True` and `Resize` added to
`op_block_list`.

Input: `images`, 1x3x768x768, RGB, 0 to 1, letterboxed with grey 114.
Classes in order: bacterial_leaf_blight, rice_blast, brown_spot, leaf_scald.
