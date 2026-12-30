defmodule Mix.Tasks.Spellweaver.Check do
  @moduledoc """
  Check the spelling of the project using cspell.
  """

  use Mix.Task

  @impl Mix.Task
  def run(args) do
    config = [
      args: ~w(),
      cd: Path.expand("."),
      env: %{}
    ]

    Application.put_env(:bun, :spellweaver, config)

    working_dir =
      :code.priv_dir(:spellweaver)
      |> Path.join("bun")

    File.mkdir_p(working_dir)

    {cspell_version, remaining_args} = extract_cspell_version(args)
    cspell_package = "cspell@#{cspell_version}"

    {target_dir, args} =
      case remaining_args do
        [] ->
          {File.cwd!(), []}

        [target_dir | args] ->
          {target_dir, args}
      end

    cspell_args =
      ~w(--bun --cwd=#{working_dir} cspell) ++
        ~w(-r #{target_dir}) ++
        args ++
        [target_dir]

    with :ok <- ensure_installed(cspell_package, cspell_version, working_dir),
         :ok <- create_script(working_dir),
         # Options are found here, both docs and --help are lying
         # https://github.com/streetsidesoftware/cspell/tree/main/packages/cspell#options
         0 <-
           run_(cspell_args) do
      Mix.shell().info("Spellcheck passed.")
      :ok
    else
      _status ->
        Mix.raise("Spellcheck failed.")
    end
  end

  cond do
    Code.ensure_loaded?(JSON) ->
      defdelegate encode!(data), to: JSON
      defdelegate decode!(data), to: JSON

    Code.ensure_loaded?(Jason) ->
      defdelegate encode!(data), to: Jason
      defdelegate decode!(data), to: Jason
  end

  # Downloading cspell pulls in all of its dictionary packages, so we only do
  # it when the requested version is not already in place. That makes repeat
  # runs work offline and lets CI cache the install directory.
  defp ensure_installed(cspell_package, cspell_version, working_dir) do
    if installed_version(working_dir) == cspell_version do
      Mix.shell().info("Using installed #{cspell_package}")
      :ok
    else
      ensure_package_json(working_dir)

      case add(~w(#{cspell_package} --cwd=#{working_dir})) do
        0 -> :ok
        status -> status
      end
    end
  end

  # Without a package.json here Bun walks up the directory tree and installs
  # into the first parent project that has one.
  defp ensure_package_json(working_dir) do
    pkg_path = Path.join(working_dir, "package.json")

    if not File.exists?(pkg_path) do
      File.write!(pkg_path, "{}\n")
    end
  end

  # Only an exact version can match, so tags and ranges like "latest" or "^9"
  # are always resolved again by Bun.
  defp installed_version(working_dir) do
    with true <- File.exists?(Path.join(working_dir, "package.json")),
         {:ok, contents} <-
           File.read(Path.join(working_dir, "node_modules/cspell/package.json")),
         %{"version" => version} <- decode!(contents) do
      version
    else
      _ -> nil
    end
  rescue
    _ -> nil
  end

  defp create_script(working_dir) do
    pkg_path = Path.join(working_dir, "package.json")

    new_pkg =
      pkg_path
      |> File.read!()
      |> decode!()
      |> Map.put("scripts", %{"spell" => "node cspell"})
      |> encode!()

    File.write!(pkg_path, new_pkg)
    :ok
  end

  defp extract_cspell_version(args) do
    case OptionParser.parse(args, strict: [cspell_version: :string]) do
      {[cspell_version: version], remaining_args, _errors} ->
        {version, remaining_args}

      _ ->
        # We default to 9.4.0 because 9.6.0 is broken at the time of writing
        # and 9.5.0 was never released.
        {"9.4.0", args}
    end
  end

  defp add(args) do
    bun("add", args)
  end

  defp run_(args) do
    bun("run", args)
  end

  defp bun(command, args) do
    Bun.install_and_run(:spellweaver, [command | args])
  end
end
