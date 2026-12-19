{ lib, ... }: {
  context = import ./context;
  providers = import ./providers;
  model = import ./model { inherit lib; };
  references = import ./references;
  skills = import ./skills;
}
