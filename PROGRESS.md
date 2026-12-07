## Completed
- Studio "Untitled RPG" (placeId 111629835902785); studio id đổi mỗi lần mở (hiện 6c140206-e64e-4914-846c-87bb47d913d1) → luôn list_roblox_studios
- Inventory v1+v2 (phím I, BagConfig, ShopService)
- 5 nhân vật đủ code: Brawler, Gunslinger, Omni, Phantom, Chrono. Hạ tầng mỗi nhân vật: Shared.Config.<X>Config, Server.Services.<X>Service, Controllers.<X>Vfx, <X>Animations; HudController.Apply<X>Loadout, SelectController, ShopController
- "THỪA HƯỞNG SỨC MẠNH": giữ avatar R6 cá nhân, chọn nhân vật = mảnh ghép + hào quang (AlienMorph.ApplyOverlay), CharacterService
- Hệ di chuyển (mẫu Ultimate R6): Shift giữ=chạy, nhấp=Dash; C ngồi; Z bò; stamina ở <X>Config.Stamina; anim KFS trong ReplicatedStorage.AnimLibrary (RegisterKeyframeSequence runtime, CHỈ client local thấy)
- Omni X/revert khôi phục avatar; Chuột phải = Guard (Parry/Evade) cả 5 class, playtest OK
- Gunslinger V2 XONG: 2 tay 2 súng 12 viên (GsAmmoR/L, luân phiên, tự nạp 1.6s, HUD "P r | T l (n/12)"), anim G_Shot/G_ShotL/G_Reload (đã đo vai quay ~80° rồi về 0 khi nạp), ngoại hình chỉ còn khăn + 2 súng (khăn có vật lý Verlet: AnimationController.updateScarfPhysics, chỉ client local)
- (12-06 chat 31) Q luân phiên R/L (đo 3R+3L), E 2 viên R+L cùng lúc (mỗi viên 0.6 dmg, đo 1R+1L), F-Rapid luân phiên (đo 3R+3L); GunslingerVfx.muzzlePos(...,hand) dùng Left Arm khi Hand=L; skill không trừ GsAmmo (dùng mana). Console sạch
- (12-06 chat 31) LOCK-ON playtest OK bằng phím O thật: xoay mặt về mục tiêu (faceErr 0), AutoRotate=false, camera dist ~14, cả người+mục tiêu trong khung; wheel đổi mục tiêu theo hướng X màn hình (cuộn xuống = sang trái), O lần 2 nhả
- (12-06 chat 31) Xóa debug [GsReloadDbg]; lỗi "G_Reload không phát" trước đó là do test dùng require() riêng (bản module khác với game)

- (12-06 chat 32) THỂ LỰC kiểu Genshin: StarterPlayerScripts.StaminaSystem viết lại = CUNG 1/4 (28 mảnh, CONFIG.ArcStart=45/ArcSpan=90 = bên PHẢI crosshair, đổi ArcStart để xoay chỗ khác; CanvasGroup) đồng tâm crosshair giữa màn hình, bán kính 64px, ẨN khi đầy (mờ sau 0.7s), hiện khi chạy/hồi; xanh→vàng→cam→đỏ khi kiệt; CONFIG.DrainScale=0.6 (chạy lâu ~+67%, Gunslinger ~7.5s), RegenDelay 1.0. Playtest OK (29/72→5/72 khi chạy, tự ẩn sau khi đầy). Studio id mới 6c140206-e64e-4914-846c-87bb47d913d1. CHƯA xem mắt (bán kính 64/độ dày có hợp crosshair không)

## In Progress
- (12-06 chat 33) Rà lại: console sạch (chỉ cảnh báo asset không quyền đã biết), Studio đã Stop về Edit. Mọi mục dưới đây đều là kiểm tra bằng MẮT/cảm giác của user → AI không tự chốt được, chờ user báo chỉnh
- Chưa xem bằng mắt: tia đạn súng trái, khăn vật lý (gravity -38, damp 2.2, gió, tấm va lưng z=0.66 cần chỉnh theo mắt), chuỗi khăn có xuyên lưng/chân khi lùi?, chạy/ngồi/bò/nhảy/rơi, VFX Guard, VFX/anim Omni+Chrono
- Rủi ro: lock-on Lerp root.CFrame mỗi frame có thể chọi skill/Dash xoay riêng; strafe anim khi chạy ngang lúc lock; skill server đặt WalkSpeed tạm xung đột Crouching (đã hook BaseWalkSpeed)

## Next Step
- (12-07 chat 38, ĐANG LÀM) Đang sửa ChronoVfx (Controllers): (a) Q ghim mục tiêu như M1 + không có mục tiêu thì lao ra trước tầm đánh; (b) stand = rig R6 THẬT (Model Humanoid+Motor6D chuẩn R6, HRP anchored, animate bằng Motor6D.Transform: tay/chân phải Right=ANG(0,0,φ) Left=ANG(0,0,-φ) φ>0=ra trước; thân dùng HRP.CFrame=up). Studio id 07bb9918-0c07-441a-8ede-09595bf2c6be. Xong thì playtest console rồi báo user xem mắt M1 x4 + Q
- (12-07 chat 37, VIỆC ĐẦU TIÊN CHAT SAU) User yêu cầu: (a) Q (Barrage) phải GHIM THEO MỤC TIÊU như M1 (hiện chỉ ghim khi pickTarget tìm được; nếu không có mục tiêu thì vẫn lao về phía trước tầm đánh, không đứng tại chỗ); (b) BỎ cách ghép khối Part thành stand (6 khối R6 hiện tại trong ChronoVfx.getStand/updateStands) → dùng 1 AVATAR R6 THẬT của Roblox (Model có Humanoid+Motor6D, vd Players:CreateHumanoidModelFromDescription(R6) hoặc clone rig R6, tint màu/độ trong suốt stand, anchor/CanCollide=false, chỉ client) rồi ANIMATE bằng xoay Motor6D.C0 (Right/Left Shoulder, Hip, Neck, RootJoint) hoặc AnimationTrack; giữ logic ghim mục tiêu/slot M1 theo st.Step, nhịp đấm e, Q lao tới + chùm nắm đấm ma cùng hướng (giữ phần ghost). Sau đó user xem mắt
- (12-07 chat 37) CODE XONG, chưa xem mắt (console sạch, tạo 9 khối stand + 56 khối tay ma đúng; script test không đo được hướng nắm đấm do bắt không đúng lúc Q → cần user tự bấm Q xem). Đã đổi stand = 6 khối R6 (Torso 2x2x1, Head, ArmL/R, LegL/R 1x2x1 × Scale, xoay quanh vai/hông; bỏ IK 3 khúc, solveLimb/seg còn nhưng không dùng cho stand) + Q = 28 nắm đấm ma bay cùng hướng face, so le cao/thấp/trái/phải, vệt đuôi phía sau, vòng lặp từ stand tới quá mục tiêu 3.2 studio; chân phải giơ ra trước 78°. Chỉnh ở updateStands (ChronoVfx). User xem mắt M1 x4 + Q rồi báo. YÊU CẦU GỐC: (1) stand Chrono phải GIỐNG R6 (6 khối: Head/Torso/2 Arm/2 Leg, khớp Motor6D kiểu R6, đấm bằng xoay vai/hông như R6, không rig 17 khối); (2) Q ORA ORA KHÔNG xếp chỏm cầu/bông hoa nữa → thiết kế như ảnh user: stand lao tới, 1 chân co gối, nhiều nắm đấm ma bay về CÙNG 1 HƯỚNG ĐẤM (so le cao/thấp/trái/phải, chùm hình nón dẹt đằng trước), vệt tốc độ kéo dài phía sau mỗi nắm đấm; sửa trong ChronoVfx (Controllers). Sau đó user xem mắt
- (12-07 chat 36) Studio id mới 07bb9918-0c07-441a-8ede-09595bf2c6be. ChronoConfig.Stand đã có Scale/TargetRange/Ghosts nhưng ChronoVfx (Controllers, dòng ~120-210 khối stand cũ, updateStands/getStand; Punch/Barrage/Pierce/startZone gọi getStand) ĐÃ VIẾT LẠI XONG (code, chưa xem mắt): rig 17 khối (thân/đầu/mắt/ngực + 2 tay 3 khúc IK + 2 chân 3 khúc IK), ghim mục tiêu (lock-on ưu tiên, else gần tâm màn hình trong TargetRange), slot M1 theo st.Step (1 trái-trước,2 phải-trước,3 sau lưng mục tiêu,4 uppercut thấp), Q=ORA ORA 28 tay ma chỏm cầu + chân superman; bản stand cũ bọc comment --[==[ ]==] trong ChronoVfx (xóa được sau khi duyệt). Playtest: console sạch, 17 khối tạo đúng. User cần xem mắt: M1 x4, Q/E/R/F rồi báo chỉnh
- (12-06 chat 35) ĐANG viết lại STAND Chrono trong ChronoVfx (khối stand cũ = 1 khối+2 tay): rig người đủ đầu/mặt/thân/2 tay 3 khúc/2 chân 3 khúc; GHIM THEO MỤC TIÊU (chọn gần tâm màn hình, lock-on ưu tiên, ChronoConfig.Stand.TargetRange~9 studs; slot M1 mỗi nhát 1 điểm: trước-phải/trước-trái/sau lưng/uppercut thấp); M1 xoay thân+rướn chân cùng bên tay đấm, chân co ra sau; Q=ORA ORA: 1 chân co gối kiểu superman, thân lắc, 2 tay + ~28 tay ma xếp chỏm cầu quanh mục tiêu đấm cực nhanh. Sau khi sửa: user xem mắt Chrono (M1 x4, Q/E/R/F) rồi báo chỉnh
- (12-06 chat 34) ChronoAnimations kiểu TSB (đã làm, chờ xem mắt)
- Sao lưu (user): File->Download a Copy game.rbxl vào Desktop\Roblox-Git, nhắn 'Đã lưu' để chạy sync.bat (Studio đang Edit, đã Stop)
- User xem mắt các mục "Chưa xem bằng mắt" rồi báo chỉnh
- Mở rộng nếu muốn: áp 2-tay/giới hạn khớp vai cho skill Gunslinger R (dynamite), bán aimbot (Config AimAssist={Cone,MaxCorrect,Range}, server chọn mục tiêu nón ~10°, lệch tối đa ~6°); tận dụng lock-on cho aimbot
- Công tắc R6/R15 CHƯA làm (game dựng trên R6, cần thiết kế riêng)
- Publish KFS thật để người chơi khác thấy anim rồi thay id; chưa copy Turning/FallSystem/IK/Footsteps/CustomShiftLock mẫu; xóa folder mẫu ServerStorage['Ultimate R6 Movement System by Arczi'] sau khi publish
- Chuột phải nâng cao: parry phản đòn thật, tốn stamina/mana

## Context / Constraints
- Game "Anime Action RPG" v0.2.0; Luau, comment/log tiếng Việt (Omni*/Select* là --!nonstrict)
- Trang bị: ItemConfig (tối đa 4); BagConfig vật phẩm phụ
- Remote nằm ở ReplicatedStorage.Remote: ShopSync, ShopAction {Buy/Sell/UseItem/RequestSync}; CombatAction {M1/Dash/Guard/Skill/Transform/SelectCharacter/JudgeAim}; CombatEffect (server→client). Dummy: Workspace.World.Dummies (TrainingDummy_Normal -7,3,-20; _Heavy 7,3.7,-20), spawn ở (0,0.5,0)
- Phím: B/G shop, I túi, M chọn nhân vật, T bánh xe alien, 1-0 biến hình, X về người, Q/E/R/F, Chuột phải=Guard, O khóa mục tiêu (wheel đổi), Shift nhấp=lướt/giữ=chạy, C ngồi, Z bò
- Test: Client execute_luau fire CombatAction {Action="SelectCharacter",ClassId="X"}, chờ ~5s sau start_play; user_keyboard_input/user_mouse_input cho phím/wheel (cần moveTo trước khi scroll). BẪY: require() trong execute_luau tạo BẢN MODULE RIÊNG, không phản ánh game thật → test hành vi bằng input thật hoặc đo thuộc tính thật (Humanoid, C0, attr)
- Sửa script bằng multi_edit (không .Source khi script đang mở), kiểm cú pháp loadstring; Studio kẹt Play → start_stop_play(false) trước khi sửa
- script_grep trần 50 kết quả, không dùng ký tự '(' trong query; không WaitForChild vô hạn trong test
- Trục R6: Hip/Shoulder Z=tiến/lùi, X=ngang; Root joint Y=lùi/tiến, Z=lên/xuống
- Trước khi lưu: kiểm console không có 'Infinite yield'; chưa lưu DataStore; đường dẫn tuyệt đối C:\Users\bao\Desktop\Roblox-Git
- Cảnh báo asset không quyền (sound 87304538225333/139985956189349/124829818510825, 203785492) có từ trước, bỏ qua
- KHÔNG dump cả cây folder mẫu (Dummy hàng nghìn Keyframe)
