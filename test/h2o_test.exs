defmodule H2oTest do
  use ExUnit.Case
  doctest H2o

  test "greets the world" do
    assert H2o.hello() == :world
  end
end
