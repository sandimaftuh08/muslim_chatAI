defmodule MuslimChatWeb.PageControllerTest do
  use MuslimChatWeb.ConnCase

  test "GET /", %{conn: conn} do
    conn = get(conn, ~p"/")
    response = html_response(conn, 200)
    assert response =~ "MUSLIM"
    assert response =~ "Belajar Islam Lebih Mudah dengan"
    assert response =~ "Mulai Bertanya"
  end
end
