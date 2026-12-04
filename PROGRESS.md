## Completed
- Studio "Untitled RPG" (placeId 111629835902785); studio id đổi mỗi lần mở (hiện c2907999-a2a7-4469-a679-54fc0fc81ca1) → luôn list_roblox_studios
- Inventory v1+v2 (phím I, BagConfig, ShopService)
- 5 nhân vật có code đủ: Brawler (playtest OK), Gunslinger (OK), Omni, Phantom (chưa test M1/Q/E/R/F), Chrono (chưa xem VFX/anim bằng mắt)
- Hạ tầng mỗi nhân vật: Shared.Config.<X>Config, Server.Services.<X>Service, Controllers.<X>Vfx, <X>Animations; HudController.Apply<X>Loadout, SelectController thẻ, ShopController
- Thiết kế "THỪA HƯỞNG SỨC MẠNH": giữ avatar cá nhân (R6), chọn nhân vật = mảnh ghép + hào quang (AlienMorph.ApplyOverlay), CharacterService (spawnAvatar/ApplyClass/SpawnCustomCharacter)
- (12-04 chat 5) HỆ DI CHUYỂN MỚI theo mẫu Ultimate R6 Movement (playtest OK với Brawler): StarterCharacterScripts{Animate, Crouching}, StarterPlayerScripts.StaminaSystem, StarterGui.Vignette; spawnAvatar gỡ Animate mặc định + clone StarterCharacterScripts vào avatar
  - Shift giữ (>=0.22s) = chạy (sprint = max(base*1.75, 20.5), tốn stamina); Shift nhấp (<0.22s, xử lý khi thả phím trong CombatController) = Dash; C = ngồi (toggle, speed=base*0.5); Z = bò
  - Tốc độ nền: attr char "BaseWalkSpeed" (server hook WalkSpeed → attr). Stamina: attr char StaminaDrain/StaminaRegen set trong ApplyClass theo bảng StaminaProfiles (CharacterService): Brawler 20/15, Gunslinger 22/14, Phantom 15/16, Chrono 24/12, Omni 30/10
  - AnimationController: không còn pose di chuyển cho người chơi (restoreJoints khôi phục C0); vẫn giữ PlayAction/PlayHitReaction overlay + dummy idle; đã xóa R6_Uppercut_Right, R6_VirtualR15
  - Anim: id mẫu KHÔNG có quyền ("not authorized") → 12 KeyframeSequence trong ReplicatedStorage.AnimLibrary (Loop/Priority đã chỉnh), Animate/Crouching dùng RegisterKeyframeSequence runtime (CHỈ client local thấy), fallback id R6 mặc định Roblox
  - Folder mẫu đã chuyển vào ServerStorage['Ultimate R6 Movement System by Arczi'] (nguồn KFS; xóa sau khi publish)

## In Progress
- Chưa xem bằng mắt: chạy/ngồi/bò/nhảy/rơi + overlay chiến đấu (M1/skill) chồng lên anim mặc định có lệch tay chân không
- Rủi ro còn lại: (c) Omni biến hình gọi AlienMorph.Apply đổi màu/đầu avatar, nút X chưa khôi phục avatar gốc; (d) tóc/phụ kiện đầu vs mảnh ghép Head; skill server đặt WalkSpeed tạm có thể xung đột Crouching (đã hook attr BaseWalkSpeed)
- Việc phụ: thẻ Omni cắt chữ "Boulderon • Cự Nhân Đá Cổ" (SelectController.setupOmniPreview TextSize 18→15)

## Next Step
- (12-05 chat 12) Omni: spawn OK + M1 x2 + T + 1 + Q + X không lỗi console (chỉ cảnh báo asset cũ). Studio đã Stop (Edit). Chưa xem mắt VFX/anim Omni + Chrono, chưa xác nhận X khôi phục avatar gốc (rủi ro c). Việc kế: sửa Omni revert avatar gốc (AlienMorph), thẻ Omni TextSize 18→15
- (12-04 chat 11) Chrono: spawn OK + M1 x3 + Q/E/R/F không lỗi console (chỉ cảnh báo asset cũ). Studio đã Stop (Edit), id c2907999-a2a7-4469-a679-54fc0fc81ca1 (luôn list_roblox_studios). Chọn class: Client execute_luau fire CombatAction {Action="SelectCharacter",ClassId="Chrono"}, chờ ~4s sau start_play. Còn: xem VFX/anim Chrono bằng mắt (user tự xem hoặc video_capture), rồi test Omni (M1/Transform T/1-0, X về người)
- (12-04 chat 8) Phantom: chọn qua remote CombatAction payload {Action="SelectCharacter",ClassId="Phantom"} (bảng, KHÔNG phải 2 đối số) → spawn OK, Q/E/R/F không lỗi console. Chưa xem anim/VFX/M1 bằng mắt. Studio đang ở Play → start_stop_play(false) trước khi sửa. Gunslinger OK từ chat 7. Đang chờ user sao lưu rồi chat mới
- Playtest chọn từng class (M): Chrono/Omni (Phantom đã chạy phím không lỗi, còn M1 + xem mắt) (mảnh ghép bay vào, skill, hồi sinh đúng class, anim di chuyển mặc định + overlay)
- Omni revert avatar gốc; hào quang/hạt đẹp hơn; Option menu công tắc R6/R15 (attr AvatarRig)
- Publish KFS thật (user dùng Animation Editor) để người chơi khác thấy anim rồi thay id; chưa copy Turning/FallSystem/IK/Footsteps/CustomShiftLock/camera shake của mẫu
- <X>Config.Stamina chưa làm (đang dùng bảng StaminaProfiles); chuột phải (dodge/parry theo nhân vật) để dành làm sau
- Chưa sao lưu: user File->Download a Copy game.rbxl (Desktop\Roblox-Git) rồi nhắn 'Đã lưu' để chạy sync.bat

## Context / Constraints
- Game "Anime Action RPG" v0.2.0; Luau, comment/log tiếng Việt (Omni*/Select* là --!nonstrict)
- Trang bị: ItemConfig (tối đa 4); BagConfig vật phẩm phụ
- Remote: ShopSync, ShopAction {Buy/Sell/UseItem/RequestSync}; CombatAction {M1/Dash/Skill/Transform/SelectCharacter/JudgeAim}; CombatEffect (server→client)
- Phím: B/G shop, I túi, M chọn nhân vật, T bánh xe alien, 1-0 biến hình, X về người, Q/E/R/F, Shift nhấp=lướt/giữ=chạy, C ngồi, Z bò
- Test: user_mouse_input = tọa độ GUI; user_keyboard_input gửi phím cho Client; dummy Heavy (7,3.75,-20), Normal (-7,3,-20); Studio kẹt Play → start_stop_play(false) trước khi sửa script
- Sửa Source script bằng execute_luau (Edit datamodel) chạy tốt; Enum.PoseEasingStyle không có Quart/Quint; task.wait trả 1 giá trị
- script_read dải dòng có thể lỗi → đọc bằng execute_luau (Source split, chặn l[n] nil); script_grep trần 50 kết quả
- Trước khi lưu: kiểm console không có 'Infinite yield'
- Chưa lưu DataStore; đường dẫn file dùng tuyệt đối C:\Users\bao\Desktop\Roblox-Git (không dùng %USERPROFILE% trong filesystem tool)
- KHÔNG dump cả cây folder mẫu (Dummy hàng nghìn Keyframe)
- Cảnh báo asset không quyền (sound 87304538225333/139985956189349/124829818510825 và 203785492) có từ trước, bỏ qua
