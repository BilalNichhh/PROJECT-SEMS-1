program GameCacingEdukasi;

{$mode objfpc}{$H+}// Mengubah aturan bahasa Pascal ke versi modern agar beberapa code SDL bisa dibolehin oleh compiler Pascal

uses
  SysUtils, SDL3;// Untuk ngecall fungsi dari SDL3 dan SysUtils MENTION FOR SysUtils (Unit standar Pascal untuk ngolah teks dan konversi tipe data seperti IntToStr())

const
  GRID_W = 20;// Jumlah kotak kesamping
  GRID_H = 13;// Jumlah kotak kebawah
  CELL_SIZE = 40;// Ukuran perkotak sebesar 40 Pixel
  HUD_HEIGHT = 80;// Tinggi HUD sebesar 80 Pixel

  WINDOW_W = GRID_W * CELL_SIZE;// Lebar untuk window SDLnya
  WINDOW_H = (GRID_H * CELL_SIZE) + HUD_HEIGHT;// Panjang untuk window SDLnya

  ARAH_ATAS  = 1;// Konstanta pengganti untuk tidak menebak 1 kearah mana dan seterusnya
  ARAH_BAWAH = 2;
  ARAH_KIRI  = 3;
  ARAH_KANAN = 4;

var
  window: PSDL_Window;// Untuk menjadi tempat penyimpanan sementara 
  renderer: PSDL_Renderer;// Untuk ngerender gamenya melalui data yang disimpan melalui var window
  event: TSDL_Event;// Tempat penyimpanan sementara untuk kejadian yang terjadi dalam game seperti tombol keyboard untuk ubah arah cacing

  cacingX, cacingY: array[1..50] of Integer;// Untuk menyimpan koordinat dari badan cacingnya yang maksimal 50
  panjangCacing: Integer;// Menyimpan jumlah badan cacing yang aktif
  arah, arahBerikutnya: Integer;//Menyimpan arah gerak yang aktif dan antrian arah selanjutnya agar tidak bug

  angka1, angka2, jawabanBenar, jawabanSalah, jawabanSalah2: Integer;// menyimpan dua angka soal serta jawaban benar dan salah berbentuk integer atau bilangan bulat

  targetBenarX, targetBenarY: Integer;// Untuk menyimpan koordinat jawaban benar yang ditampilin diarena
  targetSalahX, targetSalahY, targetSalah2X, targetSalah2Y: Integer;// Untuk menyimpan koordinat jawaban salah yang ditampilin diarena

  gameJalan, gameOver: Boolean;// Untuk menyimpan true atau false sebelum gamenya jalan atau selesai
  skor, nyawa, i: Integer;// Untuk menyimpan skor, nyawa, dan i untuk perulangan yang digunakan
  lastTick, currentTick: UInt64;// Mencatatkan waktu dalam milidetik untuk ngegantiin fungsi dari delay yang bertipe data UInt64 (Unsigned Integer 64-bit)

procedure GenerateSoalDanTarget;// untuk membungkus perintah yang ada didalam layaknya kardus dan tinggal dicall aja untuk mengerjakan perintah yang ada didalamnya
begin
  angka1 := Random(10) + 1;// Generate angka untuk soal dengan random dari 1 - 10
  angka2 := Random(10) + 1;
  jawabanBenar := angka1 + angka2;// Menambahkan jawaban dari dua angka yang sudah digenerate menjadi jawaban benar

  repeat
    jawabanSalah := jawabanBenar + (Random(5) - 2);// generate jawaban salah dari jawaban benar + random(5)-2
  until (jawabanSalah <> jawabanBenar) and (jawabanSalah >= 0);//terus diulang sampai jawaban salah tidak sama dengan jawaban benar dan jawabannya tidak boleh <=0

  targetBenarX := Random(GRID_W - 4) + 2;// generate koordinat tempat jawabannya muncul
  targetBenarY := Random(GRID_H - 4) + 2;

  repeat
    targetSalahX := Random(GRID_W - 4) + 2;// generate koordinat tempat jawaban salah muncul
    targetSalahY := Random(GRID_H - 4) + 2;
  until (Abs(targetBenarX - targetSalahX) > 2) or (Abs(targetBenarY - targetSalahY) > 2);// terus diulang sampai koordinatnya berjarak minimal 3 kotak dari jawaban benar
  
  repeat
    jawabanSalah2 := jawabanBenar + (Random(7) - 3);// generate jawaban salah kedua
  until (jawabanSalah2 <> jawabanBenar) and (jawabanSalah2 <> jawabanSalah) and (jawabanSalah2 >= 0);// terus diulang sampai nilai jawaban salah tidak sama dengan jawaban salah pertama maupun yang benar dan bernilai >0

  repeat
    targetSalah2X := Random(GRID_W - 4) + 2;// generate koordinat jawaban salah yang kedua
    targetSalah2Y := Random(GRID_H - 4) + 2;
  until ((abs(targetBenarX - targetSalah2X) > 2) or (abs(targetBenarY - targetSalah2Y) > 2)) and ((abs(targetSalahX - targetSalah2X) > 2) or (abs(targetSalahY - targetSalah2Y) > 2));// terus diulang sampai koordinatnya tidak sama dengan koordinat jawaban benar dan salah pertama
end;

procedure ResetGame;
begin
  panjangCacing := 5;// panjang array awal dari badan cacingnya 
  cacingX[1] := 5; cacingY[1] := 1;// isi dari arraynya berupa koordinat badannya
  cacingX[2] := 4; cacingY[2] := 1;
  cacingX[3] := 3; cacingY[3] := 1;
  cacingX[4] := 2; cacingY[4] := 1;
  cacingX[5] := 1; cacingY[5] := 1;

  arah := ARAH_KANAN;// isi awal dari variabelnya kearah kanan agar saat game dimulai cacing langsung bergerak kearah kanan
  arahBerikutnya := ARAH_KANAN;// isi sementara sebelum player memencet arah lain
  skor := 0;// skor awal player
  nyawa := 3;// nyawa awal player
  gameOver := False;// menandai game belum kalah, kalau true game akan dinyatakan selesai atau sudah kalah
  GenerateSoalDanTarget;// untuk langsung mengenerate soal, jawaban, dan koordinatnya
end;

procedure GambarKotak(gridX, gridY: Integer; r, g, b: UInt8);// sama sebagai label tapi memiliki parameter berbentuk variabel yang hanya bisa digunakan sementara untuk procedure ini
var
  rect: TSDL_FRect;// variabel yang mempunyai tipe data TSDL_FRect yang memiliki 4 sub var yaitu x, y, w, h
begin
  rect.x := gridX * CELL_SIZE + 1;//nentuin titik pojok kiri kotaknya 
  rect.y := gridY * CELL_SIZE + 1;//nentuin titik pojok atas kotaknya
  rect.w := CELL_SIZE - 2;// untuk nentuin lebar kotaknya ke arah kanan sebesar 38 piksel
  rect.h := CELL_SIZE - 2;// untuk nentuin tinggi kotaknya kearah bawah sebesar 38 piksel
  SDL_SetRenderDrawColor(renderer, r, g, b, 255);//mengatur warna dari kotaknya
  SDL_RenderFillRect(renderer, @rect);//perintah untuk mengeksekusi render kotaknya
end;

procedure RenderTeksSkala(x, y, skala: real; teks: string; r, g, b: UInt8);
begin
  SDL_SetRenderDrawColor(renderer, r, g, b, 255);// mengatur tingkat tembus pandang teksnya
  SDL_SetRenderScale(renderer, skala, skala);// untuk mengatur ukuran fontnya
  SDL_RenderDebugText(renderer, x / skala, y / skala, PChar(teks));//ngeeksekusi tulisannya dan ngubah tulisannya agar dapat diterima oleh compilernya
  SDL_SetRenderScale(renderer, 1.0, 1.0); // mereset skalanya agar siap digunakan ulang
end;

procedure UpdateLogikaGame;
begin
  arah := arahBerikutnya;// Untuk mengunci arah gerak dari antrian gerak cacingnya 

  for i := panjangCacing downto 2 do// perulangan mundur dari ekor ke leher cacingnya berdasarkan array
  begin
    cacingX[i] := cacingX[i - 1];// ngegeser koordinat x dari tiap badan cacingnya
    cacingY[i] := cacingY[i - 1];// ngegeser koordinat y dari tiap badan cacingnya
  end;

  case arah of// jika value dari variabel arahnya berubah makan arah cacingnya akan berubah
    ARAH_ATAS:  Dec(cacingY[1]);//jika ke atas, koordinat y cacingnya akan dikurangi 1
    ARAH_BAWAH: Inc(cacingY[1]);//jika ke bawah, koordinat y cacingnya akan ditambah 1
    ARAH_KIRI:  Dec(cacingX[1]);//jika ke kiri, koordinar x cacingnya akan dikurangi 1
    ARAH_KANAN: Inc(cacingX[1]);//jika ke kanan, koordinat x cacingnya akan ditambah 1
  end;

  if (cacingX[1] <= 0) or (cacingX[1] >= GRID_W - 1) or
      (cacingY[1] <= 0) or (cacingY[1] >= GRID_H - 1) then// untuk mengecek apakah kepala cacingnya atau array 1 nya nabrak tembok dari arenanya atau tidak
  begin
    Dec(nyawa);//jika iya nyawa akan dikurangi 1
    if nyawa <= 0 then//untuk mengecek apakah nyawa player kurang dari atau sama dengan nol
    begin
      gameOver := True;//jika iya maka variabel gameOver akan jadi true yang sebelumnya adalah false
      Exit;//agar langsung keluar dari procedure ini dan melanjutkan programnya
    end;

    for i := 1 to panjangCacing do//kalau nyawa cacingnya masih tersisa maka akan mereset posisi cacingnya dan arah geraknya
    begin
      cacingX[i] := 1;
      cacingY[i] := 1;
    end;
    arah := ARAH_KANAN;
    arahBerikutnya := ARAH_KANAN;
  end;

  if (cacingX[1] = targetBenarX) and (cacingY[1] = targetBenarY) then//untuk mengecek apakah kepala cacingnya menabrak jawaban benar
  begin
    skor := skor + 10;//skor player akan bertambah 10 setiap menabrak jawaban benar
    if panjangCacing < 50 then//untuk mengecek jika panjang cacingnya kurang dari 50
    begin
      Inc(panjangCacing);//jika iya maka panjang cacingnya akan bertambah 1
      cacingX[panjangCacing] := cacingX[panjangCacing -1];//menaruh posisi koordinat untuk ekor cacing yang baru dari ekor cacing yang lama
      cacingY[panjangCacing] := cacingY[panjangCacing -1];
    end;
    GenerateSoalDanTarget;//jika sudah menabrak maka akan mengenerate jawaban dan soal yang baru
  end;

  if (cacingX[1] = targetSalahX) and (cacingY[1] = targetSalahY) then//untuk mengecek apakah kepala cacingnya menabrak jawaban yang salah
  begin
    Dec(nyawa);//jika iya maka nyawa player akan berkurang 1
    if nyawa <= 0 then
      gameOver := True
    else
      GenerateSoalDanTarget;//jika sudah menabrak jawabannya maka akan mengenerate soal dan jawabannya yang baru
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
  teksSoal, teksStatus: string;// variabel untuk menampung soal dan teks hud gamenya
begin
  SDL_SetRenderDrawColor(renderer, 25, 28, 36, 255);// Set warna background arenanya
  SDL_RenderClear(renderer);// menghapus gambar yang udah ke render sebelumnya

  if not gameOver then// ngecek apakah variabel gameOver masih false atau tidak dan jika masih
  begin
    for i := 0 to GRID_W - 1 do// perulangan untuk gambar tembok pembatas yang atas dan bawah
    begin
      GambarKotak(i, 0, 100, 110, 130);
      GambarKotak(i, GRID_H - 1, 100, 110, 130);
    end;
    for i := 0 to GRID_H - 1 do// perulangan untuk gambar tembok pembatas yang kiri dan kanan
    begin
      GambarKotak(0, i, 100, 110, 130);
      GambarKotak(GRID_W - 1, i, 100, 110, 130);
    end;

    GambarKotak(targetBenarX, targetBenarY, 250, 204, 21);// untuk gambar kotak kuning jawaban benar
    RenderTeksSkala(targetBenarX * CELL_SIZE + 4, targetBenarY * CELL_SIZE + 12, 2.0, IntToStr(jawabanBenar), 20, 20, 20);//untuk nulis jawaban benarnya diatas kotak kuningnya

    GambarKotak(targetSalahX, targetSalahY, 250, 204, 21);// untuk gambar kotak kuning jawaban salah pertama 
    RenderTeksSkala(targetSalahX * CELL_SIZE + 4, targetSalahY * CELL_SIZE + 12, 2.0, IntToStr(jawabanSalah), 20, 20, 20);// untuk nulis jawaban salahnya diatas kotak kuningnya

    GambarKotak(targetSalah2X, targetSalah2Y, 250, 204, 21);// untuk gambar kotak kuning jawaban salah kedua
    RenderTeksSkala(targetSalah2X * CELL_SIZE + 4, targetSalah2Y * CELL_SIZE + 12, 2.0, IntToStr(jawabanSalah2), 20, 20, 20);// untuk nulis jawaban salahnya diatas kotak kuningnya 

    GambarKotak(cacingX[1], cacingY[1], 80, 250, 120);// untuk gambar kepala cacingnya bewarna hijau
    for i := 2 to panjangCacing do//perulangan untuk badan cacingnya mulai dari array indeks kedua
      GambarKotak(cacingX[i], cacingY[i], 40, 180, 80);//untuk gambar badan cacingnya bewarna hijua yang lebih gelap

    teksSoal := Format('SOAL: %d + %d = ?', [angka1, angka2]);//untuk ngerangkai teks soal
    teksStatus := Format('NYAWA: %d  |  SKOR: %d  |  [ESC] Keluar', [nyawa, skor]);//untuk ngerangkai informasi player di hudnya

    RenderTeksSkala(20, (GRID_H * CELL_SIZE) + 15, 2.0, teksSoal, 255, 255, 255);//untuk nampilin teks soal yang sudah dirangkai
    RenderTeksSkala(20, (GRID_H * CELL_SIZE) + 48, 1.5, teksStatus, 180, 220, 255);//untuk nampilin informasi yang sudah dirangkai
  end
  else
  begin
    RenderTeksSkala(WINDOW_W div 2 - 120, WINDOW_H div 2 - 80, 3.0, 'GAME OVER!', 255, 85, 85);//jika gameOver bernilai true maka akan menulis teks ini
    RenderTeksSkala(WINDOW_W div 2 - 259, WINDOW_H div 2 - 20, 1.8, 'Hebat! Kamu sudah belajar berhitung.', 255, 255, 255);
    RenderTeksSkala(WINDOW_W div 2 - 108, WINDOW_H div 2 + 20, 2.0, Format('Skor Akhir: %d', [skor]), 80, 250, 120);//untuk menampilkan informasi skor yang sudah didapatkan player
    RenderTeksSkala(WINDOW_W div 2 - 246, WINDOW_H div 2 + 70, 1.5, 'Tekan [SPACE] Main Lagi atau [ESC] Keluar', 200, 200, 200);
  end;

  SDL_RenderPresent(renderer);//untuk menampilkan seluruh gambar yang sudah disusun diprocedure ini
end;

begin
  Randomize;// untuk ngerandomize semua yang memakai random() dan memastikan untuk tidak mendapat pola yang sama

  if not SDL_Init(SDL_INIT_VIDEO) then// untuk mengecek apakah sdlnya bisa diinisialisasi atau tidak
  begin
    WriteLn('Gagal inisialisasi SDL3: ', SDL_GetError);
    Halt(1);// untuk memberhentikan paksa program atau terminate
  end;

  if not SDL_CreateWindowAndRenderer('Game Cacing Edukasi - SDL3', WINDOW_W, WINDOW_H, 0, @window, @renderer) then//untuk mengecek apakah sdlnya bisa membuat window gamenya atau tidak
  begin
    WriteLn('Gagal membuat Window/Renderer: ', SDL_GetError);
    SDL_Quit;
    Halt(1);
  end;

  ResetGame;// memanggil procedure ResetGame dan menjalankannya
  gameJalan := True;// Mengisi value boolean dari gameJalan menjadi True
  lastTick := SDL_GetTicks;// Mencatat waktu awal game sebesar milidetik sebagai patokan dari gamenya

  while gameJalan do// untuk mengulang semua looping selama gamenya berjalan
  begin
    while SDL_PollEvent(@event) do// untuk mengecek ada kejadian apa aja yang masuk saat gamenya jalan
    begin
      case event.type_ of// untuk mengecek kejadian apa yang terjadi
        SDL_EVENT_QUIT:
          gameJalan := False;//jika player memencet tombol x diwindownya akan membuat value gameJalan menjadi False

        SDL_EVENT_KEY_DOWN:// jika player memencet suatu tombol maka
          begin
            if event.key.key = SDLK_ESCAPE then// kalau yang ditekan [Esc] maka value gameJalan menjadi False
              gameJalan := False
            else if gameOver and (event.key.key = SDLK_SPACE) then// kalau sudah game over dan player memencet [Space]
              ResetGame// game akan direset kembali
            else if not gameOver then // kalau belum game over
            begin
              case event.key.key of// cek tombol mana yang ditekan
                SDLK_UP:    if arah <> ARAH_BAWAH then arahBerikutnya := ARAH_ATAS;// kalau arah sebelumnya tidak sama dengan arah kebawah maka arah cacing selanjutnya keatas
                SDLK_DOWN:  if arah <> ARAH_ATAS  then arahBerikutnya := ARAH_BAWAH;//kalau arah sebelumnya tidak sama dengan arah keatas maka arah cacing selanjutnya kebawah
                SDLK_LEFT:  if arah <> ARAH_KANAN then arahBerikutnya := ARAH_KIRI;//kalau arah sebelumnya tidak sama dengan arah kekanan maka arah cacing selanjutnya kekiri
                SDLK_RIGHT: if arah <> ARAH_KIRI  then arahBerikutnya := ARAH_KANAN;//kalau arah sebelumnya tidak sama dengan arah kekiri maka arah cacing selanjutnya kekanan
              end;
            end;
          end;
      end;
    end;

    currentTick := SDL_GetTicks;// mencatatkan waktu saat ini dari gamenya
    if (not gameOver) and (currentTick - lastTick >= 120) then//kalau belum game over dan waktunya sudah berlalu minimal 120 milidetik
    begin
      UpdateLogikaGame;// maka akan ngecall procedure UpdateLogikaGame dan menjalankan procedurenya
      lastTick := currentTick;// memperbarui waktu untuk patokan langkah selanjutnya
    end;

    RenderLayar;// ngecall procedure RenderLayar untuk bisa menampilkan informasi yang ada digamenya
    SDL_Delay(16);// memberi jeda ke CPU agar tidak kerja terus terusan
  end;

  SDL_DestroyRenderer(renderer);//menghapus semua data yang masuk ke renderer
  SDL_DestroyWindow(window);//menghapus windownya
  SDL_Quit;//keluar dari program sdlnya
  readln;
end.
