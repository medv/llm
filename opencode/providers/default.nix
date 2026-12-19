{
  makeOpenAiCompatible = { url, models }: {
    npm = "@ai-sdk/openai-compatible";

    options = {
      baseURL = url;
    };

    inherit models;
  };
}
