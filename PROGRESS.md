## Completed
- Studio "Untitled RPG" (placeId 111629835902785); studio id đổi mỗi lần mở (hiện 139653f7-fed6-4425-af22-e13831cc1bae) → luôn list_roblox_studios
- Inventory v1+v2 (phím I, BagConfig, ShopService)
- 5 nhân vật đủ code: Brawler, Gunslinger, Omni, Phantom, Chrono. Hạ tầng mỗi nhân vật: Shared.Config.<X>Config, Server.Services.<X>Service, Controllers.<X>Vfx, <X>Animations; HudController.Apply<X>Loadout, SelectController, ShopController
- "THỪA HƯỞNG SỨC MẠNH": giữ avatar R6 cá nhân, chọn nhân vật = mảnh ghép + hào quang (AlienMorph.ApplyOverlay), CharacterService
- Hệ di chuyển: Shift giữ=chạy, nhấp=Dash; C ngồi; Z bò; stamina ở <X>Config.Stamina; anim KFS trong ReplicatedStorage.AnimLibrary (chỉ client local thấy)
- Omni X/revert khôi phục avatar; Chuột phải = Guard (Parry/Evade) cả 5 class, playtest OK
- Gunslinger V2: 2 tay 2 súng 12 viên, Q/E/F luân phiên R/L, khăn Verlet (client)
- LOCK-ON (phím Y, wheel đổi mục tiêu; đã đổi từ O) bản cơ bản + fallback mục tiêu gần nhất 60 studs + tự chuyển mục tiêu khi chết (CHƯA playtest bản mới)
- THỂ LỰC kiểu Genshin: StaminaSystem cung 1/4 quanh crosshair. Crosshair ẩn vĩnh viễn
- Chrono stand R6 thật + ảo ảnh tay + 20 ảo ảnh Scatter + vệt gió; GHOST_REACH=0.75
- Brawler Q = dư ảnh nắm đấm khổng lồ (fistScale 0.8, 6 cú); F = CityScale (Nova 120, R Overdrive 90)
- Boss_Wanderer "Quỷ Vương Hộ Pháp" (DummyService) đi lang thang
- Camera kiểu Elden Ring (distance 13, shoulder 2.0); AutoAimController (M1/Q/E/R/F tự quay về mục tiêu; Gunslinger dùng GetAimPoint)

## In Progress
- (12-08 chat 55) User báo: khi khóa Y, thân nhân vật quay qua quay lại theo hướng di chuyển (giật). Nghi: AutoRotate bị CombatController bật lại (turnBodyBy/faceAimLocally) giữa lúc CameraController Lerp root về mục tiêu. ĐANG SỬA: CameraController set attribute LockOnActive trên character + ép AutoRotate=false & zero AngularVelocity trong khối lock; CombatController khôi phục AutoRotate = not LockOnActive. CHƯA playtest.
- Chưa xem mắt: AutoAim Gunslinger M1 (chat 52), AutoAim M1/Q/E/R/F (chat 51), camera Elden Ring, Q Brawler, CityScale, Chrono Q ghost, boss, tia đạn súng trái, khăn, chạy/ngồi/bò, VFX Guard, cung thể lực
- Rủi ro: lock-on Lerp root.CFrame mỗi frame (CameraController ~dòng 398) có thể chọi skill/Dash xoay riêng; strafe anim khi chạy ngang lúc lock (Animate chỉ có anim chạy tiến); skill server đặt WalkSpeed tạm xung đột Crouching

## Next Step
- Playtest phím Y: khóa dummy, đi ngang A/D + lùi S xem thân có còn giật/quay theo hướng đi không; M1 rồi đi tiếp; kiểm console. Nếu vẫn giật → xem Animate (StarterCharacterScripts) và Crouching có xoay Root/Torso theo MoveDirection không
- Playtest AutoAim Gunslinger (đứng lệch dummy bấm M1 xem đạn bay về dummy)
- Hỏi user gửi lại video Saitama để làm lại anim Brawler (M1 x4, Q/E/R/F ở AnimationController/PlayAction): xoắn thân 50-70°, về thế thủ nhanh ~0.25s, cú cuối là đá, Q xoắn trái-phải
- Sao lưu (user): File->Download a Copy game.rbxl vào Desktop\Roblox-Git, nhắn 'Đã lưu' để chạy sync.bat
- Mở rộng nếu muốn: giới hạn khớp vai cho Gunslinger R (dynamite), AimAssist cone, công tắc R6/R15, publish KFS thật, parry phản đòn thật

## Context / Constraints
- Game "Anime Action RPG" v0.2.0; Luau, comment/log tiếng Việt (Omni*/Select* là --!nonstrict)
- Trang bị: ItemConfig (tối đa 4); BagConfig vật phẩm phụ
- Remote ở ReplicatedStorage.Remote: ShopSync, ShopAction {Buy/Sell/UseItem/RequestSync}; CombatAction {M1/Dash/Guard/Skill/Transform/SelectCharacter/JudgeAim}; CombatEffect (server→client). Dummy: Workspace.World.Dummies (TrainingDummy_Normal -7,3,-20; _Heavy 7,3.7,-20), spawn (0,0.5,0)
- Phím: B/G shop, I túi, M chọn nhân vật, T bánh xe alien, 1-0 biến hình, X về người, Q/E/R/F, Chuột phải=Guard, Y khóa mục tiêu (wheel đổi), Shift nhấp=lướt/giữ=chạy, C ngồi, Z bò
- Test: Client execute_luau fire CombatAction {Action="SelectCharacter",ClassId="X"}, chờ ~5s sau start_play; user_keyboard_input/user_mouse_input cho phím/wheel. BẪY: require() trong execute_luau tạo BẢN MODULE RIÊNG → test bằng input thật hoặc đo thuộc tính thật
- Sửa script bằng multi_edit (không .Source khi script đang mở); Studio kẹt Play → start_stop_play(false) trước khi sửa. script_read dùng end_line_one_indexed_inclusive
- script_grep trần 50 kết quả, không dùng '(' trong query; không WaitForChild vô hạn trong test
- Trục R6: Hip/Shoulder Z=tiến/lùi, X=ngang; Root joint Y=lùi/tiến, Z=lên/xuống
- Trước khi lưu: kiểm console không có 'Infinite yield'; chưa lưu DataStore; đường dẫn tuyệt đối C:\Users\bao\Desktop\Roblox-Git
- Cảnh báo asset không quyền (sound 87304538225333/139985956189349/124829818510825, 203785492) có từ trước, bỏ qua
- KHÔNG dump cả cây folder mẫu (Dummy hàng nghìn Keyframe)
- AnimationController.computeLocomotionPose hiện KHÔNG được gọi (code chết); locomotion thật nằm ở StarterCharacterScripts.Animate
