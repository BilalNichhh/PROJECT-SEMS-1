program GameCacingEdukasiSDL3;

{$mode objfpc}{$H+}

uses
  SysUtils, SDL3;

const
  GRID_W = 20;
  GRID_H = 13;
  CELL_SIZE = 40;
  HUD_HEIGHT = 80;

  WINDOW_W = GRID_W * CELL_SIZE;
  WINDOW_H = (GRID_H * CELL_SIZE) + HUD_HEIGHT;

  ARAH_ATAS  = 1;
  ARAH_BAWAH = 2;
  ARAH_KIRI  = 3;
  ARAH_KANAN = 4;

var
  window: PSDL_Window;
  renderer: PSDL_Renderer;
  event: TSDL_Event;

  cacingX, cacingY: array[1..100] of Integer;
  panjangCacing: Integer;
  arah, arahBerikutnya: Integer;

  angka1, angka2, jawabanBenar, jawabanSalah, jawabanSalah2: Integer;

  targetBenarX, targetBenarY: Integer;
  targetSalahX, targetSalahY, targetSalah2X, targetSalah2Y: Integer;

  gameJalan, gameOver: Boolean;
  skor, nyawa, i: Integer;
  lastTick, currentTick: UInt64;

procedure GenerateSoalDanTarget;
begin
  angka1 := Random(10) + 1;
  angka2 := Random(10) + 1;
  jawabanBenar := angka1 + angka2;

  repeat
    jawabanSalah := jawabanBenar + (Random(5) - 2);
  until (jawabanSalah <> jawabanBenar) and (jawabanSalah >= 0);

  targetBenarX := Random(GRID_W - 4) + 2;
  targetBenarY := Random(GRID_H - 4) + 2;

  repeat
    targetSalahX := Random(GRID_W - 4) + 2;
    targetSalahY := Random(GRID_H - 4) + 2;
  until (Abs(targetBenarX - targetSalahX) > 2) or (Abs(targetBenarY - targetSalahY) > 2);
  
  repeat
    jawabanSalah2 := jawabanBenar + (Random(7) - 3);
  until (jawabanSalah2 <> jawabanBenar) and (jawabanSalah2 <> jawabanSalah) and (jawabanSalah2 >= 0);

  repeat
    targetSalah2X := Random(GRID_W - 4) + 2;
    targetSalah2Y := Random(GRID_H - 4) + 2;
  until ((abs(targetBenarX - targetSalah2X) > 2) or (abs(targetBenarY - targetSalah2Y) > 2)) and ((abs(targetSalahX - targetSalah2X) > 2) or (abs(targetSalahY - targetSalah2Y) > 2));
end;

procedure ResetGame;
begin
  panjangCacing := 5;
  cacingX[1] := 5; cacingY[1] := 1;
  cacingX[2] := 4; cacingY[2] := 1;
  cacingX[3] := 3; cacingY[3] := 1;
  cacingX[4] := 2; cacingY[4] := 1;
  cacingX[5] := 1; cacingY[5] := 1;

  arah := ARAH_KANAN;
  arahBerikutnya := ARAH_KANAN;
  skor := 0;
  nyawa := 3;
  gameOver := False;
  GenerateSoalDanTarget;
end;

procedure GambarKotak(gridX, gridY: Integer; r, g, b: UInt8);
var
  rect: TSDL_FRect;
begin
  rect.x := gridX * CELL_SIZE + 1;
  rect.y := gridY * CELL_SIZE + 1;
  rect.w := CELL_SIZE - 2;
  rect.h := CELL_SIZE - 2;
  SDL_SetRenderDrawColor(renderer, r, g, b, 255);
  SDL_RenderFillRect(renderer, @rect);
end;

procedure RenderTeksSkala(x, y, skala: Single; teks: string; r, g, b: UInt8);
begin
  SDL_SetRenderDrawColor(renderer, r, g, b, 255);
  SDL_SetRenderScale(renderer, skala, skala);
  SDL_RenderDebugText(renderer, x / skala, y / skala, PChar(teks));
  SDL_SetRenderScale(renderer, 1.0, 1.0); 
end;

procedure UpdateLogikaGame;
begin
  arah := arahBerikutnya;

  for i := panjangCacing downto 2 do
  begin
    cacingX[i] := cacingX[i - 1];
    cacingY[i] := cacingY[i - 1];
  end;

  case arah of
    ARAH_ATAS:  Dec(cacingY[1]);
    ARAH_BAWAH: Inc(cacingY[1]);
    ARAH_KIRI:  Dec(cacingX[1]);
    ARAH_KANAN: Inc(cacingX[1]);
  end;

  if (cacingX[1] <= 0) or (cacingX[1] >= GRID_W - 1) or
      (cacingY[1] <= 0) or (cacingY[1] >= GRID_H - 1) then
  begin
    Dec(nyawa);
    if nyawa <= 0 then
    begin
      gameOver := True;
      Exit;
    end;

    for i := 1 to panjangCacing do
    begin
      cacingX[i] := 1;
      cacingY[i] := 1;
    end;
    arah := ARAH_KANAN;
    arahBerikutnya := ARAH_KANAN;
  end;

  if (cacingX[1] = targetBenarX) and (cacingY[1] = targetBenarY) then
  begin
    skor := skor + 10;
    if panjangCacing < 50 then
    begin
      Inc(panjangCacing);
      cacingX[panjangCacing] := cacingX[panjangCacing -1];
      cacingY[panjangCacing] := cacingY[panjangCacing -1];
    end;
    GenerateSoalDanTarget;
  end;

  if (cacingX[1] = targetSalahX) and (cacingY[1] = targetSalahY) then
  begin
    Dec(nyawa);
    if nyawa <= 0 then
      gameOver := True
    else
      GenerateSoalDanTarget;
  end;

  if (cacingX[1] = targetSalah2X) and (cacingY[1] = targetSalah2Y) then
  begin
    Dec(nyawa);
    if nyawa <= 0 then
      gameOver := True
    else
      GenerateSoalDanTarget;
  end;
end;

procedure RenderLayar;
var
  teksSoal, teksStatus: string;
begin
  SDL_SetRenderDrawColor(renderer, 25, 28, 36, 255);
  SDL_RenderClear(renderer);

  if not gameOver then
  begin
    for i := 0 to GRID_W - 1 do
    begin
      GambarKotak(i, 0, 100, 110, 130);
      GambarKotak(i, GRID_H - 1, 100, 110, 130);
    end;
    for i := 0 to GRID_H - 1 do
    begin
      GambarKotak(0, i, 100, 110, 130);
      GambarKotak(GRID_W - 1, i, 100, 110, 130);
    end;

    GambarKotak(targetBenarX, targetBenarY, 250, 204, 21);
    RenderTeksSkala(targetBenarX * CELL_SIZE + 4, targetBenarY * CELL_SIZE + 12, 2.0, IntToStr(jawabanBenar), 20, 20, 20);

    GambarKotak(targetSalahX, targetSalahY, 250, 204, 21);
    RenderTeksSkala(targetSalahX * CELL_SIZE + 4, targetSalahY * CELL_SIZE + 12, 2.0, IntToStr(jawabanSalah), 20, 20, 20);

    GambarKotak(targetSalah2X, targetSalah2Y, 250, 204, 21);
    RenderTeksSkala(targetSalah2X * CELL_SIZE + 4, targetSalah2Y * CELL_SIZE + 12, 2.0, IntToStr(jawabanSalah2), 20, 20, 20);

    GambarKotak(cacingX[1], cacingY[1], 80, 250, 120);
    for i := 2 to panjangCacing do
      GambarKotak(cacingX[i], cacingY[i], 40, 180, 80);

    teksSoal := Format('SOAL: %d + %d = ?', [angka1, angka2]);
    teksStatus := Format('NYAWA: %d  |  SKOR: %d  |  [ESC] Keluar', [nyawa, skor]);

    RenderTeksSkala(20, (GRID_H * CELL_SIZE) + 15, 2.0, teksSoal, 255, 255, 255);
    RenderTeksSkala(20, (GRID_H * CELL_SIZE) + 48, 1.5, teksStatus, 180, 220, 255);
  end
  else
  begin
    RenderTeksSkala(WINDOW_W div 2 - 120, WINDOW_H div 2 - 80, 3.0, 'GAME OVER!', 255, 85, 85);
    RenderTeksSkala(WINDOW_W div 2 - 259, WINDOW_H div 2 - 20, 1.8, 'Hebat! Kamu sudah belajar berhitung.', 255, 255, 255);
    RenderTeksSkala(WINDOW_W div 2 - 108, WINDOW_H div 2 + 20, 2.0, Format('Skor Akhir: %d', [skor]), 80, 250, 120);
    RenderTeksSkala(WINDOW_W div 2 - 246, WINDOW_H div 2 + 70, 1.5, 'Tekan [SPACE] Main Lagi atau [ESC] Keluar', 200, 200, 200);
  end;

  SDL_RenderPresent(renderer);
end;

begin
  Randomize;

  if not SDL_Init(SDL_INIT_VIDEO) then
  begin
    WriteLn('Gagal inisialisasi SDL3: ', SDL_GetError);
    Halt(1);
  end;

  if not SDL_CreateWindowAndRenderer('Game Cacing Edukasi - SDL3', WINDOW_W, WINDOW_H, 0, @window, @renderer) then
  begin
    WriteLn('Gagal membuat Window/Renderer: ', SDL_GetError);
    SDL_Quit;
    Halt(1);
  end;

  ResetGame;
  gameJalan := True;
  lastTick := SDL_GetTicks;

  while gameJalan do
  begin
    while SDL_PollEvent(@event) do
    begin
      case event.type_ of
        SDL_EVENT_QUIT:
          gameJalan := False;

        SDL_EVENT_KEY_DOWN:
          begin
            if event.key.key = SDLK_ESCAPE then
              gameJalan := False
            else if gameOver and (event.key.key = SDLK_SPACE) then
              ResetGame
            else if not gameOver then
            begin
              case event.key.key of
                SDLK_UP:    if arah <> ARAH_BAWAH then arahBerikutnya := ARAH_ATAS;
                SDLK_DOWN:  if arah <> ARAH_ATAS  then arahBerikutnya := ARAH_BAWAH;
                SDLK_LEFT:  if arah <> ARAH_KANAN then arahBerikutnya := ARAH_KIRI;
                SDLK_RIGHT: if arah <> ARAH_KIRI  then arahBerikutnya := ARAH_KANAN;
              end;
            end;
          end;
      end;
    end;

    currentTick := SDL_GetTicks;
    if (not gameOver) and (currentTick - lastTick >= 120) then
    begin
      UpdateLogikaGame;
      lastTick := currentTick;
    end;

    RenderLayar;
    SDL_Delay(16);
  end;

  SDL_DestroyRenderer(renderer);
  SDL_DestroyWindow(window);
  SDL_Quit;
  readln;
end.
