## Completed
- Studio "Untitled RPG" (placeId 111629835902785); studio id đổi mỗi lần mở (hiện 9c59b9de-71e6-4abe-956f-f7ac9e21bb48) → luôn list_roblox_studios
- Inventory v1+v2 (phím I, BagConfig, ShopService)
- 5 nhân vật đủ code: Brawler, Gunslinger, Omni, Phantom, Chrono. Hạ tầng mỗi nhân vật: Shared.Config.<X>Config, Server.Services.<X>Service, Controllers.<X>Vfx, <X>Animations; HudController.Apply<X>Loadout, SelectController, ShopController
- "THỪA HƯỞNG SỨC MẠNH": giữ avatar R6 cá nhân, chọn nhân vật = mảnh ghép + hào quang (AlienMorph.ApplyOverlay), CharacterService
- Hệ di chuyển: Shift giữ=chạy, nhấp=Dash; C ngồi; Z bò; stamina ở <X>Config.Stamina; anim KFS trong ReplicatedStorage.AnimLibrary (chỉ client local thấy)
- Omni X/revert khôi phục avatar; Chuột phải = Guard (Parry/Evade) cả 5 class, playtest OK
- Gunslinger V2: 2 tay 2 súng 12 viên, Q/E/F luân phiên R/L, khăn Verlet (client)
- LOCK-ON (phím Y, wheel đổi mục tiêu) bản cơ bản + fallback 60 studs + tự chuyển mục tiêu khi chết (CHƯA playtest bản mới)
- THỂ LỰC kiểu Genshin: StaminaSystem cung 1/4 quanh crosshair. Crosshair ẩn vĩnh viễn
- Chrono stand R6 thật + ảo ảnh tay + 20 ảo ảnh Scatter + vệt gió; GHOST_REACH=0.75
- Brawler Q = dư ảnh nắm đấm khổng lồ; F = CityScale (Nova 120, R Overdrive 90)
- Boss_Wanderer "Quỷ Vương Hộ Pháp" (DummyService) đi lang thang
- Camera kiểu Elden Ring (distance 13, shoulder 2.0); AutoAimController (M1/Q/E/R/F tự quay về mục tiêu)

## In Progress
- (12-08 chat 60) User: anim ĐẤM mọi nhân vật 'chả đâu vào đâu'. Đang làm lại: AnimationController thêm punchPose (gồng→bật đấm giật→giữ→thu, tay đấm ~95°, tay thủ nâng, xoắn thân+lao) dùng cho M1_1/M1_2/M1_4 (Brawler + Omni generic); VfxController AttackAnim thêm step 4 (trước đây KHÔNG phát anim) + kéo dài 0.34/0.42/0.5s; M1_3 spin ease. Chrono C_Punch (ChronoAnimations keyframe TSB) giữ nguyên, chỉ chỉnh nếu user vẫn chê. CHƯA playtest.
- (12-08 chat 58) Smoke-test Gunslinger (Shift lướt + Q/E/R/F) bằng start_play: console KHÔNG có lỗi cú pháp/runtime từ VfxController/AnimationController/CombatService (chỉ cảnh báo asset cũ). Chưa xem mắt chất lượng anim/VFX.
- (12-08 chat 57) User yêu cầu: (a) Flash NGẮN lại → Speed 250, Duration 0.06 (~15 stud), dư ảnh ngắn hơn; (b) Roll Gunslinger lộn 'thật' hơn → anim 3 pha (ngồi nén / lộn co người / tiếp đất ngồi rồi đứng) + server quay thân theo hướng lướt; (c) VFX NHIỀU LỚP cho mọi chiêu: helper spawnLayeredSkillBurst trong VfxController hook ở đầu HandleEffect cho Type=SkillVfx (lõi sáng, vòng đất, vòng đứng, cột sáng, tia lửa, vòng trễ; màu theo ClassId). ĐÃ VIẾT XONG code (CombatService Flash 250x0.06 + lookAt hướng lướt; AnimationController DashRoll 3 pha; VfxController spawnLayeredSkillBurst + flash 5 dư ảnh + lõi trắng 2 đầu). CHƯA playtest/kiểm console (lỗi cú pháp?).
- (12-08 chat 56) Shift Dash theo bản chất nhân vật. Brawler/mặc định = SLIDE (đạp chân rồi giữ tư thế lao như ảnh user: thân chúi ~62°, 1 tay sau 1 tay trước), Gunslinger = ROLL (lộn 1 vòng 360° kiểu Souls, 0.55s, Speed 36), Phantom+Chrono = FLASH (Speed ~420, Duration 0.07 ≈ 3 frame + 8 ảo ảnh dọc đường + vệt neon). Omni giữ nguyên (OmniVfx.Dash).
  ĐÃ VIẾT XONG CODE cả 3 chỗ (chat 56): (1) CombatService.handleDash chọn dashStyle + cfg riêng, gửi Style/Distance/Duration, applyVelocityImpulse có tham số maxForce; (2) AnimationController pose "Dash"(slide)/"DashRoll"/"DashFlash"; (3) VfxController nhánh DashVfx theo Style + spawnFlashAfterimages. CHƯA PLAYTEST (có thể cần chỉnh góc khớp/khoảng cách Flash).
- (chat 55) Lock-on Y: thân quay giật theo hướng đi. Đã sửa: CameraController set attr LockOnActive + ép AutoRotate=false; CombatController khôi phục AutoRotate = not LockOnActive. CHƯA playtest.
- Chưa xem mắt: AutoAim Gunslinger/M1/Q/E/R/F, camera Elden Ring, Q Brawler, CityScale, Chrono Q ghost, boss, tia đạn súng trái, khăn, chạy/ngồi/bò, VFX Guard, cung thể lực
- Rủi ro: lock-on Lerp root.CFrame mỗi frame (CameraController ~dòng 398) → Roll lộn không theo hướng đi khi đang khóa; Flash tốc độ cao có thể xuyên tường mỏng

## Next Step
- (chat 61) start_play, test M1 x4 Brawler (kiểm console lỗi punchPose, xem mắt nhịp đấm/tay ~95°), Omni M1; nếu Chrono C_Punch/Gunslinger/Phantom vẫn bị chê thì chỉnh tiếp từng class
- (chat 59) Test Phantom/Chrono Shift đo khoảng cách ~15 stud (execute_luau đo vị trí trước/sau), Brawler Shift slide; rồi tới Y lock-on
- Playtest chat 57: Gunslinger Shift (lộn có ngồi nén/tiếp đất đẹp chưa), Phantom/Chrono Shift (ngắn ~15 stud), Q/E/R/F mỗi class (VFX nhiều lớp có quá rối/lag không; chỉnh k, số lớp); kiểm console lỗi VfxController/AnimationController
- Playtest Dash từng class (code đã xong, chưa chạy thử): Brawler Shift (slide), Gunslinger Shift (lộn đúng 1 vòng), Phantom/Chrono Shift (flash + dư ảnh); kiểm console
- Playtest phím Y lock-on (đi ngang A/D, lùi S, M1) + AutoAim Gunslinger
- Hỏi user gửi lại video Saitama để làm lại anim Brawler (M1 x4, Q/E/R/F): xoắn thân 50-70°, về thế thủ ~0.25s, cú cuối là đá
- Sao lưu (user): File->Download a Copy game.rbxl vào Desktop\Roblox-Git, nhắn 'Đã lưu' để chạy sync.bat

## Context / Constraints
- Game "Anime Action RPG" v0.2.0; Luau, comment/log tiếng Việt (Omni*/Select* là --!nonstrict)
- Trang bị: ItemConfig (tối đa 4); BagConfig vật phẩm phụ
- Remote ở ReplicatedStorage.Remote: ShopSync, ShopAction; CombatAction {M1/Dash/Guard/Skill/Transform/SelectCharacter/JudgeAim}; CombatEffect (server→client). Dummy: Workspace.World.Dummies, spawn (0,0.5,0)
- Phím: B/G shop, I túi, M chọn nhân vật, T bánh xe alien, 1-0 biến hình, X về người, Q/E/R/F, Chuột phải=Guard, Y khóa mục tiêu, Shift nhấp=lướt/giữ=chạy, C ngồi, Z bò
- Test: Client execute_luau fire CombatAction {Action="SelectCharacter",ClassId="X"}, chờ ~5s sau start_play; user_keyboard_input/user_mouse_input cho phím. BẪY: require() trong execute_luau tạo BẢN MODULE RIÊNG
- Sửa script bằng multi_edit (không .Source khi script đang mở); Studio kẹt Play → start_stop_play(false) trước khi sửa. script_read dùng end_line_one_indexed_inclusive
- script_grep trần 50 kết quả, không dùng '(' trong query; không WaitForChild vô hạn trong test
- Trục R6: Root joint Angles X dương = chúi tới; Shoulder/Hip X dương = đưa tới trước, Z trái âm = dang ra
- Trước khi lưu: kiểm console không có 'Infinite yield'; chưa lưu DataStore; đường dẫn tuyệt đối C:\Users\bao\Desktop\Roblox-Git
- Cảnh báo asset không quyền (sound 87304538225333/139985956189349/124829818510825, 203785492) có từ trước, bỏ qua
- KHÔNG dump cả cây folder mẫu (Dummy hàng nghìn Keyframe)
- AnimationController.computeLocomotionPose KHÔNG được gọi (code chết); locomotion thật ở StarterCharacterScripts.Animate
- Dash server: CombatService.handleDash (LinearVelocity MaxForce 65000 qua applyVelocityImpulse); client: VfxController nhánh "DashVfx" (Omni dùng "OmniDash")
