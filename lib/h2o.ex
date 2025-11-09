defmodule H2o do

  def hello do
    case Application.ensure_all_started(:exla) do
      {:ok, _} ->
        IO.puts("✅ EXLA started successfully.")

        # 💥 修正ポイント: ここでEXLAをグローバルデフォルトに設定します
        Nx.global_default_backend(EXLA.Backend)

        current_backend = Nx.default_backend()
        IO.puts("Current default backend is now: #{inspect(current_backend)}")

        # エラーが発生していた行は、モジュールとしてチェックするように修正します
        if current_backend |> elem(0) == EXLA.Backend do
          IO.puts("Inference will use the best device available (likely GPU if found).")
        else
          IO.puts("Warning: EXLA was started but not set as the default backend.")
        end

      {:error, reason} ->
        IO.puts("❌ EXLA failed to start: #{inspect(reason)}. Falling back to CPU...")
        # EXLAが失敗した場合、Nx.BinaryBackendが使用されることになります。
    end

    repo =
      {:local, "/home/user/model_cerulean-orangutan"}

    {:ok, model_info} =
      Bumblebee.load_model(repo)

    {:ok, tokenizer} =
      Bumblebee.load_tokenizer(repo)

    # 1. generation_config を直接初期化
    generation_config =
      %Bumblebee.Text.GenerationConfig{}

    # 2. 最終修正点: pad_token_id を model_info.spec から安全に取得
    # :pad_token_id は model_info の :spec 内に直接定義されています
    pad_token_id =
      model_info.spec.pad_token_id

    # pad_token_id が nil かどうかをチェック（nilなら eos_token_idをフォールバックとして使用）
    # 警告を避けるため、念のため model_info.spec.eos_token_id も確認します。
    # 提示された構造体には :eos_token_id がないため、pad_token_id のみを使用します。
    # もし pad_token_id が nil の場合に備えて、nilチェックの || を残しておきます。
    token_id_to_use =
      pad_token_id ||
        model_info.spec.eos_token_id

    # 3. 必要な設定を generation_config に追加
    generation_config =
      generation_config
      |> Bumblebee.configure(max_new_tokens: 200)
      # 必須の設定: pad_token_id を追加
      |> Bumblebee.configure(pad_token_id: token_id_to_use)

    # サービングを作成
    serving =
      Bumblebee.Text.generation(model_info, tokenizer, generation_config)

    # 実行
    Nx.Serving.run(serving, "Elixirについて答えて")
    |> IO.inspect()

    :world
  end
end
