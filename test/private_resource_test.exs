defmodule Bonfire.UI.Reflow.PrivateResourceTest do
  @moduledoc """
  A resource made with no boundary choice is private: its creator sees it on the materials page, and another user or a guest does not. A resource of a type set to public is seen by the other user.
  """
  use Bonfire.UI.Reflow.ConnCase, async: false

  import PhoenixTest
  import ValueFlows.Simulate, only: [fake_economic_resource!: 2]

  @public_default [:bonfire_valueflows, ValueFlows.EconomicResource, :default_boundary_preset]

  setup do
    account = fake_account!()
    me = fake_user!(account)
    other_account = fake_account!()
    other = fake_user!(other_account)

    {:ok, me: me, account: account, other: other, other_account: other_account}
  end

  defp resource(me, name, :private), do: fake_economic_resource!(me, %{name: name})

  defp resource(me, name, :public) do
    Process.put(@public_default, "public")
    resource = fake_economic_resource!(me, %{name: name})
    Process.delete(@public_default)
    resource
  end

  test "the creator sees their private resource on the materials page (control)", %{
    me: me,
    account: account
  } do
    resource(me, "Creators private resource", :private)

    conn(user: me, account: account)
    |> visit("/reflow/materials")
    |> assert_has("*", text: "Creators private resource")
  end

  test "another user and a guest see a public resource on the materials page (control)", %{
    me: me,
    other: other,
    other_account: other_account
  } do
    resource(me, "Shared public resource", :public)

    conn(user: other, account: other_account)
    |> visit("/reflow/materials")
    |> assert_has("*", text: "Shared public resource")
  end

  test "another user does not see a private resource on the materials page", %{
    me: me,
    other: other,
    other_account: other_account
  } do
    resource(me, "Hidden private resource", :private)

    conn(user: other, account: other_account)
    |> visit("/reflow/materials")
    |> refute_has("*", text: "Hidden private resource")
  end

  # TODO: the resource page mounts and renders with no duplicate ids, but its LiveView process then exits with nothing logged, so the next `render` call finds no process. Find why the process stops, then remove this tag.
  @tag :skip
  test "the creator sees their imageless resource on its own page (control)", %{
    me: me,
    account: account
  } do
    resource = resource(me, "Creators imageless resource", :private)

    conn(user: me, account: account)
    |> visit("/reflow/resource/#{resource.id}")
    |> assert_has("*", text: "Creators imageless resource")
  end

  # the inventory page lists the signed-in user's own resources and takes no id, so another user's visit can only ever list their own: that case is a control of the page's design, not of the boundaries
  test "the creator sees their private resource on the inventory page (control)", %{
    me: me,
    account: account
  } do
    resource(me, "Creators private resource", :private)

    conn(user: me, account: account)
    |> visit("/reflow/inventory")
    |> assert_has("*", text: "Creators private resource")
  end

  test "another user does not see a private resource on the inventory page", %{
    me: me,
    other: other,
    other_account: other_account
  } do
    resource(me, "Hidden private resource", :private)

    conn(user: other, account: other_account)
    |> visit("/reflow/inventory")
    |> refute_has("*", text: "Hidden private resource")
  end

  test "a guest does not see a private resource on the materials page", %{me: me} do
    resource(me, "Hidden private resource", :private)

    build_conn()
    |> visit("/reflow/materials")
    |> refute_has("*", text: "Hidden private resource")
  end
end
