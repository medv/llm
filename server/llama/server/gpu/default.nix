{
  dual = {
    tensor_split = {
      cmd = [
        "-sm"
        "tensor"
        "-ts"
        "0.5,0.5"
      ];
    };

    layer_split = {
      cmd = [
        "-sm"
        "layer"
        "-ts"
        "0.52,0.48"
      ];
    };
  };
}
