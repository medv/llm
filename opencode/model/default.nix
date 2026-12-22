{ lib }: {
  makeCost = { unit, ... }: {
    input = unit;
    output = unit * 4;
    cache_write = unit * 1;
    cache_read = unit * 0.25;
  };

  qwen3-8-27b =
    {
      modalities ? {
        input = [
          "text"
          "image"
        ];
        output = [
          "text"
        ];
      },
      ...
    }@args:
    lib.recursiveUpdate {
      inherit modalities;

      options = {
        chat_template_kwargs = {
          enable_thinking = false;
        };

        temperature = 0.7;
        top_p = 0.80;
        presence_penalty = 1.5;
      };

      variants = {
        low = {
          chat_template_kwargs = {
            enable_thinking = true;
            reasoning_effort = "low";
          };

          options = {
            temperature = 0.85;
            top_p = 0.90;
            presence_penalty = 0.50;
          };
        };
        medium = {
          chat_template_kwargs = {
            enable_thinking = true;
            reasoning_effort = "medium";
          };

          options = {
            temperature = 0.95;
            top_p = 0.93;
            presence_penalty = 0.10;
          };
        };
        xhigh = {
          chat_template_kwargs = {
            enable_thinking = true;
            reasoning_effort = "xhigh";
          };

          options = {
            temperature = 1.0;
            top_p = 0.95;
            presence_penalty = 0.05;
          };
        };
      };
    } args;

  qwen4-35b-a3b =
    {
      modalities ? {
        input = [ "text" ];
        output = [ "text" ];
      },
      ...
    }@args:
    lib.recursiveUpdate {
      inherit modalities;

      options = {
        chat_template_kwargs = {
          enable_thinking = false;
          preserve_thinking = true;
        };

        temperature = 0.7;
        top_p = 0.80;
        top_k = 20;
        min_p = 0.0;
        presence_penalty = 1.5;
      };

      variants = {
        fast-short = {
          chat_template_kwargs = {
            enable_thinking = true;
            preserve_thinking = true;
            reasoning_effort = "xhigh";
          };

          headers = {
            x-litellm-tags = "perf:high,ctx:mid";
          };

          options = {
            temperature = 1.0;
            top_p = 0.95;
            top_k = 20;
            min_p = 0.0;
            presence_penalty = 0.0;
          };
        };
        slow-long = {
          chat_template_kwargs = {
            enable_thinking = true;
            preserve_thinking = true;
            reasoning_effort = "xhigh";
          };

          headers = {
            x-litellm-tags = "perf:low,ctx:high";
          };

          options = {
            temperature = 1.0;
            top_p = 0.95;
            top_k = 20;
            min_p = 0.0;
            presence_penalty = 0.0;
          };
        };
        image = {
          chat_template_kwargs = {
            enable_thinking = true;
            preserve_thinking = true;
            reasoning_effort = "xhigh";
          };

          headers = {
            x-litellm-tags = "cap:image";
          };

          options = {
            temperature = 1.0;
            top_p = 0.95;
            top_k = 20;
            min_p = 0.0;
            presence_penalty = 0.0;
          };
        };
      };
    } args;

  muse-glimmer-1-5-30b =
    {
      modalities ? {
        input = [ "text" ];
        output = [ "text" ];
      },
      ...
    }@args:
    lib.recursiveUpdate {
      inherit modalities;

      options = {
        chat_template_kwargs = {
          reasoning_effort = "medium";
        };
      };

      variants = {
        low = {
          chat_template_kwargs = {
            reasoning_effort = "low";
          };
        };
        medium = {
          chat_template_kwargs = {
            reasoning_effort = "medium";
          };
        };
        high = {
          chat_template_kwargs = {
            reasoning_effort = "high";
          };
        };
        xhigh = {
          chat_template_kwargs = {
            reasoning_effort = "xhigh";
          };
        };
      };
    } args;
}
