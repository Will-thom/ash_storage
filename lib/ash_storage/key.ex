defmodule AshStorage.Key do
  @moduledoc false

  alias AshStorage.Service.Context

  def generate(attachment_def, %Context{} = ctx, source) do
    case attachment_def.path do
      nil -> {:ok, AshStorage.generate_key()}
      path when is_binary(path) -> {:ok, path}
      path when is_function(path, 0) -> normalize_path(path.())
      path when is_function(path, 1) -> normalize_path(path.(ctx))
      path when is_function(path, 2) -> normalize_path(path.(ctx, source))
      path -> {:error, {:invalid_path, path}}
    end
  end

  defp normalize_path(path) when is_binary(path), do: {:ok, path}
  defp normalize_path(path), do: {:error, {:invalid_path, path}}
end
