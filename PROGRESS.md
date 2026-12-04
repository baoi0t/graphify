## Completed
- Studio "Untitled RPG" (placeId 111629835902785) kết nối OK (12-04 12:5x)
- Inventory v1+v2 (phím I, BagConfig, ShopService)
- 5 nhân vật có code đủ: Brawler, Omni, Gunslinger (playtest OK), Phantom (chưa test M1/Q/E/R/F), Chrono (smoke test server OK, CHƯA xem VFX/anim bằng mắt)
- Hạ tầng mỗi nhân vật: Shared.Config.<X>Config, Server.Services.<X>Service, Controllers.<X>Vfx, <X>Animations; HudController.Apply<X>Loadout, SelectController thẻ, ShopController
- AnimationController: separateLimbs() + combatOverlay() (tách tay/chân, tư thế chiến đấu); client quét weld tên "DynamicDecorWeld" mỗi khung để lắc phụ kiện
- Module ReplicatedStorage/R6_Uppercut_Right, R6_VirtualR15 (solver khớp ảo R15; Run/Crouch/Punch OK, chưa kiểm dấu trục Run/Crouch)

## In Progress
- (12-04 13:1x) THIẾT KẾ MỚI "THỪA HƯỞNG SỨC MẠNH" (user chốt): giữ AVATAR CÁ NHÂN (R6 hoặc R15, công tắc Option sau), chọn nhân vật = mảnh ghép (giáp/phụ kiện Part+Weld bay từ khoảng không tới) + hào quang chắp vào avatar gốc + nhận skill/chỉ số. KHÔNG dùng rig riêng AlienMorph.BuildRig nữa. R6 làm trước, R15 sau.
- ĐÃ VIẾT (12-04 13:1x, CHƯA CHẠY/PLAYTEST, có thể lỗi cú pháp):
  - AlienMorph.ApplyOverlay(model, def, assemble): chỉ Decor+Aura+Light lên avatar thật, không đổi màu/đầu; mảnh bay vào bằng Weld "DecorWeld" tween C0 (Back), xong đổi tên "DynamicDecorWeld" nếu dynamic
  - CharacterService (viết lại): spawnAvatar (Players:CreateHumanoidModelFromDescription từ HumanoidDescription của user, rig theo attr player "AvatarRig" = "R15" else R6), hookDeath, ApplyClass(player,classId,assemble) (stats/attr/Mana/Omni reset + overlay; Brawler = attachBrawlerGauntlets clone BrawlerGauntlet_Left/Right từ ServerStorage.Assets.Characters.Brawler, Weld "GauntletWeld"), SpawnCustomCharacter(player,classId,atSpawn?) = dựng lại avatar tại chỗ + ApplyClass (CombatService.SelectCharacter vẫn gọi hàm này), SpawnDefaultAvatar dùng spawnAvatar
- Rủi ro cần kiểm: (a) avatar tạo bằng CreateHumanoidModelFromDescription KHÔNG có script Animate → xem AnimationController có tự điều khiển được R6 avatar thật (tên Motor6D: Right Shoulder, Neck, Right Hip...) và ClassId nil (b) VFX/Anim tìm "BrawlerGauntlet"/FistTrail/AlienDecor/AlienAura theo tên có còn tìm thấy không (c) Omni biến hình gọi AlienMorph.Apply trực tiếp → đổi màu/đầu avatar, nút X về người cũng áp OmniConfig.Human lên avatar: CẦN làm lại để khôi phục avatar gốc (d) head accessory/tóc avatar vs mảnh ghép Head (e) tên thẻ Select/preview vẫn dùng BuildRig (ok, chỉ preview)
- Việc phụ cũ: thẻ Omni cắt chữ "Boulderon • Cự Nhân Đá Cổ" (SelectController.setupOmniPreview TextSize 18→15)

## Next Step
- (12-04 13:2x) ĐÃ KIỂM: Play chạy, console KHÔNG lỗi cú pháp CharacterService/AlienMorph, avatar mặc định spawn OK. Chỉ có cảnh báo 'ContentId rbxassetid://203785492 Asset type does not match' x3 (tìm asset này trong script, có thể ID animation sai). Studio ĐANG Ở PLAY → start_stop_play(false) trước khi sửa script.
- (12-04 13:3x) ĐÃ KIỂM (a): AnimationController.Init chạy RenderStepped cho localPlayer.Character, joints R6 theo tên (Torso/Right Shoulder...) → KHÔNG cần ClassId, avatar thật animate được (chưa xác nhận bằng mắt). Cảnh báo ContentId 203785492 KHÔNG nằm trong script nào (grep rỗng) → khả năng từ HumanoidDescription avatar, bỏ qua. Studio đã Stop (Edit mode). CHƯA sửa script nào ở chat này.
- TIẾP: Play → xác nhận bằng mắt avatar R6 animate; kiểm (b) tên BrawlerGauntlet_Left/Right/FistTrail/AlienDecor/AlienAura còn tìm thấy; rồi: bấm M chọn từng class (Brawler, Gunslinger, Phantom, Chrono, Omni) → mảnh ghép bay vào, skill hoạt động, chết hồi sinh đúng class. Xử lý rủi ro (a)-(e) theo thứ tự. Sau đó: Omni revert avatar, hào quang/hạt "từ khoảng không" đẹp hơn, Option menu công tắc R6/R15 (attr AvatarRig + solver R6_VirtualR15), rồi quay lại playtest Phantom/Chrono.

## Context / Constraints
- Studio id đổi mỗi lần mở: 4b31a897-7e77-4091-8bbc-1dd4d1988244 (12-04 13:1x); luôn list_roblox_studios
- Game "Anime Action RPG" v0.2.0; Luau, comment/log tiếng Việt (Omni*/Select* là --!nonstrict)
- Trang bị: ItemConfig (tối đa 4); BagConfig vật phẩm phụ
- Remote: ShopSync, ShopAction {Buy/Sell/UseItem/RequestSync}; CombatAction {M1/Dash/Skill/Transform/SelectCharacter/JudgeAim}; CombatEffect (server→client)
- Phím: B/G shop, I túi, M chọn nhân vật, T bánh xe alien, 1-0 biến hình, X về người, Q/E/R/F, Shift lướt
- Test: user_mouse_input = tọa độ GUI; dummy Heavy (7,3.75,-20), Normal (-7,3,-20); Studio kẹt Play → start_stop_play(false) trước khi sửa script
- Sửa Source script bằng execute_luau (Edit datamodel) đã chạy tốt; Enum.PoseEasingStyle không có Quart/Quint
- script_read dải dòng có thể lỗi → đọc bằng execute_luau (Source split); script_grep trần 50 kết quả
- Trước khi lưu: kiểm console không có 'Infinite yield'
- Chưa lưu DataStore; đường dẫn file dùng C:\Users\bao\Desktop\Roblox-Git
