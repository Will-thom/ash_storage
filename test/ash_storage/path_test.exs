defmodule AshStorage.PathTest do
  use ExUnit.Case, async: false

  alias AshStorage.Operations

  defmodule PathDomain do
    @moduledoc false
    use Ash.Domain

    resources do
      resource AshStorage.PathTest.PathBlob
      resource AshStorage.PathTest.PathAttachment
      resource AshStorage.PathTest.PathPost
    end
  end

  defmodule PathBlob do
    @moduledoc false
    use Ash.Resource,
      domain: AshStorage.PathTest.PathDomain,
      data_layer: Ash.DataLayer.Ets,
      extensions: [AshStorage.BlobResource]

    ets do
      private? true
    end

    blob do
    end

    attributes do
      uuid_primary_key :id
    end
  end

  defmodule PathAttachment do
    @moduledoc false
    use Ash.Resource,
      domain: AshStorage.PathTest.PathDomain,
      data_layer: Ash.DataLayer.Ets,
      extensions: [AshStorage.AttachmentResource]

    ets do
      private? true
    end

    attachment do
      blob_resource(AshStorage.PathTest.PathBlob)
      belongs_to_resource(:path_post, AshStorage.PathTest.PathPost)
    end

    attributes do
      uuid_primary_key :id
    end
  end

  defmodule PathPost do
    @moduledoc false
    use Ash.Resource,
      domain: AshStorage.PathTest.PathDomain,
      data_layer: Ash.DataLayer.Ets,
      extensions: [AshStorage]

    ets do
      private? true
    end

    storage do
      service({AshStorage.Service.Test, []})
      blob_resource(AshStorage.PathTest.PathBlob)
      attachment_resource(AshStorage.PathTest.PathAttachment)

      has_one_attached :avatar do
        path fn ctx, _changeset ->
          "avatars/#{ctx.actor.org_id}/#{AshStorage.generate_key()}"
        end
      end

      has_one_attached :direct_avatar do
        path fn ctx, _opts ->
          "direct/#{ctx.actor.org_id}/#{AshStorage.generate_key()}"
        end
      end
    end

    attributes do
      uuid_primary_key :id
      attribute :title, :string, allow_nil?: false
    end

    actions do
      defaults [:read, :destroy, create: [:title], update: [:title]]
    end
  end

  setup do
    AshStorage.Service.Test.reset!()
    :ok
  end

  defp create_post! do
    PathPost
    |> Ash.Changeset.for_create(:create, %{title: "test"})
    |> Ash.create!()
  end

  describe "attachment path" do
    test "uses the configured path callback for attached files" do
      post = create_post!()

      assert {:ok, %{blob: blob}} =
               Operations.attach(post, :avatar, "image",
                 filename: "avatar.jpg",
                 actor: %{org_id: "org_123"}
               )

      assert blob.key =~ ~r/\Aavatars\/org_123\/[0-9a-f]{56}\z/
      assert AshStorage.Service.Test.exists?(blob.key)
      assert {:ok, "image"} = AshStorage.Service.Test.download(blob.key, [])
    end

    test "uses the configured path callback for direct uploads" do
      assert {:ok, %{blob: blob, url: url}} =
               Operations.prepare_direct_upload(PathPost, :direct_avatar,
                 filename: "avatar.jpg",
                 actor: %{org_id: "org_123"}
               )

      assert blob.key =~ ~r/\Adirect\/org_123\/[0-9a-f]{56}\z/
      assert url =~ "/direct/#{blob.key}"
    end
  end
end
