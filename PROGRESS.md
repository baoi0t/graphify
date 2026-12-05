## Completed
- Studio "Untitled RPG" (placeId 111629835902785); studio id đổi mỗi lần mở (hiện f12a5ef4-5ffb-4ed4-9219-bd910abe664f) → luôn list_roblox_studios
- Inventory v1+v2 (phím I, BagConfig, ShopService)
- 5 nhân vật có code đủ, chạy phím không lỗi console: Brawler, Gunslinger, Omni, Phantom, Chrono (VFX/anim Omni+Chrono chưa xem bằng mắt)
- Hạ tầng mỗi nhân vật: Shared.Config.<X>Config, Server.Services.<X>Service, Controllers.<X>Vfx, <X>Animations; HudController.Apply<X>Loadout, SelectController thẻ, ShopController
- Thiết kế "THỪA HƯỞNG SỨC MẠNH": giữ avatar cá nhân (R6), chọn nhân vật = mảnh ghép + hào quang (AlienMorph.ApplyOverlay), CharacterService (spawnAvatar/ApplyClass/SpawnCustomCharacter)
- (12-04 chat 5) HỆ DI CHUYỂN theo mẫu Ultimate R6 Movement: StarterCharacterScripts{Animate, Crouching}, StarterPlayerScripts.StaminaSystem, StarterGui.Vignette; spawnAvatar gỡ Animate mặc định + clone StarterCharacterScripts vào avatar
  - Shift giữ (>=0.22s) = chạy (tốn stamina); Shift nhấp = Dash; C = ngồi; Z = bò. Tốc độ nền: attr char "BaseWalkSpeed"
  - Anim: id mẫu KHÔNG có quyền → 12 KeyframeSequence trong ReplicatedStorage.AnimLibrary, Animate/Crouching dùng RegisterKeyframeSequence runtime (CHỈ client local thấy), fallback id R6 mặc định
  - Folder mẫu ở ServerStorage['Ultimate R6 Movement System by Arczi'] (nguồn KFS; xóa sau khi publish)
- (12-05 chat 13) Omni X/revert khôi phục avatar gốc (OmniService.snapAvatar/restoreAvatar) + ẩn tóc/phụ kiện khi alien (setAccessoriesHidden); thẻ Omni TextSize 15. Playtest OK
- (12-05 chat 13) Stamina nay ở <X>Config.Stamina {Drain,Regen} (CharacterService.getStamina; Brawler 20/15, Gunslinger 22/14, Phantom 15/16, Chrono 24/12, Omni 30/10). Playtest OK
- (12-05 chat 13) CHUỘT PHẢI = Action "Guard": CombatController (MouseButton2 khi cursor khóa) → CombatService.handleGuard; <X>Config.RightClick {Kind, Cooldown, Invuln, Reduction, ReductionTime, Speed, Duration, Color}; Brawler/Chrono/Omni = Parry (bất tử ngắn + giảm sát thương), Gunslinger/Phantom = Evade (lướt né + bất tử ngắn); VFX "GuardVfx" (CombatController.playGuardVfx). Playtest cả 5 class OK (inv/dr/moved đúng, console sạch). Lưu ý: BrawlerConfig có table.freeze → thêm field TRƯỚC freeze

## In Progress
- (12-05 chat 15) ⚠️ PHÁT HIỆN: sửa chat 14 bị MẤT một phần — CombatController/GunslingerService KHÔNG có GunDir/Muzzle/GsAimDir/FromMuzzle (grep trống) => M1 thực tế phát G_Shot (không phải G_Aim), tay súng CHƯA chĩa crosshair; GunslingerAnimations/AnimationController/GunslingerVfx có code G_Aim nhưng chưa nối dây. Cần quyết định làm lại nối dây hay bỏ
- (12-05 chat 15 XONG, đã đo số, chưa xem mắt) TƯ THẾ KHỤY: KNEEL + SHOT (G_Shot 0.5s/0.6s big) trong GunslingerAnimations; combatOverlay bỏ qua G_Aim/G_Shot; GunslingerVfx.Shot đổi thời lượng. Đo khi bắn: thân hạ 1.15, chân trái ra trước, chân phải gập ra sau, roll ~0. NGHI NGỜ: tay súng BASE rsx=84 dùng trục X (sang ngang?) cần xem mắt tay có chỉ trước không
- (12-05 chat 14, phần sau KHÔNG còn đúng) ĐÃ SỬA (mã qua loadstring, CHƯA playtest/xem bằng mắt) anim Gunslinger M1 (action mới "G_Aim" 0.7s, GunslingerAnimations.AimedShoulder/GetGunAim, AnimationController.GetGunAim): tay súng chĩa thẳng tới điểm crosshair (giải IK theo C0 gốc, G_Aim giữ 0.7s) + đạn bắn theo hướng KHẨU SÚNG (client gửi GunDir/Muzzle trong payload M1; server dùng muzzle+GunDir, set attr GsAimDir cho client khác). Sửa: GunslingerAnimations, AnimationController, CombatController, GunslingerService, GunslingerVfx. Cần playtest xem bằng mắt
- Chưa xem bằng mắt: chạy/ngồi/bò/nhảy/rơi, overlay chiến đấu lệch tay chân?, VFX Guard, VFX/anim Omni+Chrono
- Rủi ro: skill server đặt WalkSpeed tạm có thể xung đột Crouching (đã hook attr BaseWalkSpeed); IsInvulnerable của Dash/Guard có thể cắt nhau (Guard dùng GuardToken, Dash thì không)

## Next Step
- (chat 15 XONG, đã đo: ép camera ngẩng 35° -> tay lên 35-42° rồi cụp về -88°; chưa xem mắt; chỉ pitch, yaw theo thân; người khác dùng attr GsAimPitch) AnimationController.gunAimPitch + GunslingerVfx.Shot set attr. YÊU CẦU ban đầu: User: tay phải giương HƯỚNG TỚI ĐIỂM ĐẶT CROSSHAIR (có pitch lên/xuống), không chỉ 90° rồi cụp. Kế hoạch: AnimationController.updateModelAnimation nhân thêm Angles(0,0,w*(pitch-4°)) lên RightShoulder cho G_Shot; pitch local = raycast camera -> điểm ngắm từ vai; người khác = attr cục bộ GsAimPitch set trong GunslingerVfx.Shot từ data.Dir
- (chat 15 XONG, đã đo chuỗi: tay rủ -> gióng thẳng fwd 0.99 -> giật y=+0.23 -> thả về y=-1.0 trong ~0.55s; chưa xem mắt; tay chĩ thẳng trước, KHÔNG theo pitch crosshair) Đã làm: AnimationController.PlayAction(...,startOffset)+GetActionProgress; GunslingerAnimations SHOT=REST->aim->recoil->REST; CombatController M1 gọi G_Shot ngay khi click; GunslingerVfx.Shot không restart. YÊU CẦU MỚI: anim M1 Gunslinger theo THỨ TỰ: tay gióng thẳng (ra trước, thân đã quay theo camera) -> bắn (giật) -> THẢ LỎLNG tay (về tư thế nghỉ). Kế hoạch: CombatController M1 gọi PlayAction(G_Shot) ngay khi click (Gunslinger); GunslingerVfx.Shot không restart nếu đang chạy (người khác: PlayAction có startOffset); frames REST->BASE aim->recoil->hold->REST
- (chat 15 CHỐT) USER BẠO BỎ tư thế khụy + ngắm theo crosshair: đã xóa KNEEL/AIM/G_Aim/AimedShoulder/GetGunAim/FromMuzzle (GunslingerAnimations, AnimationController, GunslingerVfx). Giữ: sửa trục build() + G_Shot (0.22/0.3s) bỏ qua combatOverlay; M1 tay phải chĩ thẳng trước (-0.07,0.19,-0.98 đỉnh giật), thân không hạ, roll~0. Các dòng 'KNEEL/G_Aim/crosshair/MUZZLE_DIST' bên dưới ĐÃ LỖI THỜI
- (chat 15 XONG, đã đo: khi bắn tay phải chĩ thẳng trước (-0.07,0.05,-1.00), chân trái trước/phải sau, roll~0; chưa xem mắt) Sửa lỗi tay cầm súng: đo được tay phải chĩ sang TRÁI ngang thân (-0.98,0,-0.2) vì bảng pose Gunslinger giả định x=đà tiến nhưng trục R6 thật: khớp vai/hông Z=tiến/lùi (trái tiến=Z âm, phải tiến=Z dương), X=ngang. Sửa: GunslingerAnimations.build ánh xạ lại ngữ nghĩa (rsx/lsx/lhx/rhx=tiến; rsz..=ngang; Root ry=lên/xuống, rz=tiến/lùi, rw=yaw, rr=roll; Neck nw=yaw) + chỉnh KNEEL/ComputeLocomotion. Các class khác (AnimationController poses) cùng lỗi trục nhưng chưa sửa
- (chat 15 trục R6 đã đo): Hip joint: X=ngang (+X=khép vào), Z=trước/sau (chân TRÁI trước=z ÂM, chân PHẢI trước=z DƯƠNG); Root joint: Y=lùi(+)/tiến(-), Z=LÊN(+)/xuống(-); Angles(rp,rw,rr) Root: rp+=ngả tới trước, rw=NGHIÊNG NGANG (nguyên nhân 'nghiêng 1 bên'), rr=xoay yaw trái(+); separateLimbs cộng z ±8° (2 chân cùng ra trước 8°); combatOverlay lead dùng X (ngang) => bỏ qua cho G_Aim. Plan: KNEEL cho G_Aim (rz=-1.15, trái trước 65°, phải sau 74°, rw=0)
- User xem bằng mắt tư thế khụy khi bắn M1 Gunslinger; chỉnh KNEEL (rz sâu, góc lhz/rhz) nếu chưa đẹp
- Playtest Gunslinger M1: tay chĩ đúng điểm crosshair (nhìn lên/xuống), tia đạn xuất phát từ nòng, trúng theo hướng súng; nếu tay lệch/xoáy thì chỉnh twist trong minimalRotation; nếu nòng lệch chỉnh MUZZLE_DIST (2.05)
- Sao lưu (user): File->Download a Copy game.rbxl vào Desktop\Roblox-Git, nhắn 'Đã lưu' để chạy sync.bat. Studio đang Edit (đã Stop)
- Công tắc R6/R15 (attr AvatarRig) CHƯA làm: toàn bộ game dựng trên R6 (BuildRig, ApplyOverlay theo tên Torso/Left Arm, KFS R6) → cần thiết kế riêng, không làm nút giả
- Hào quang/hạt đẹp hơn: cần mắt người xem rồi chỉnh
- Publish KFS thật (user dùng Animation Editor) để người chơi khác thấy anim rồi thay id; chưa copy Turning/FallSystem/IK/Footsteps/CustomShiftLock/camera shake của mẫu
- Chuột phải nâng cao nếu muốn: parry phản đòn thật (phát hiện hit trong cửa sổ), tốn stamina/mana

## Context / Constraints
- Game "Anime Action RPG" v0.2.0; Luau, comment/log tiếng Việt (Omni*/Select* là --!nonstrict)
- Trang bị: ItemConfig (tối đa 4); BagConfig vật phẩm phụ
- Remote: ShopSync, ShopAction {Buy/Sell/UseItem/RequestSync}; CombatAction {M1/Dash/Guard/Skill/Transform/SelectCharacter/JudgeAim}; CombatEffect (server→client)
- Phím: B/G shop, I túi, M chọn nhân vật, T bánh xe alien, 1-0 biến hình, X về người, Q/E/R/F, Chuột phải = Guard, Shift nhấp=lướt/giữ=chạy, C ngồi, Z bò
- Test: Client execute_luau fire CombatAction {Action="SelectCharacter",ClassId="X"} (bảng 1 đối số), chờ ~5s sau start_play; user_keyboard_input gửi phím cho Client; Studio kẹt Play → start_stop_play(false) trước khi sửa script (Edit datamodel không dùng được khi Play)
- Sửa Source script bằng execute_luau (Edit datamodel) chạy tốt, kiểm cú pháp bằng loadstring; Enum.PoseEasingStyle không có Quart/Quint
- script_grep trần 50 kết quả (dùng từ khóa hẹp); đọc dải dòng bằng execute_luau (Source split)
- screen_capture khi Play không đổi được camera
- Trước khi lưu: kiểm console không có 'Infinite yield'
- Chưa lưu DataStore; đường dẫn file dùng tuyệt đối C:\Users\bao\Desktop\Roblox-Git
- KHÔNG dump cả cây folder mẫu (Dummy hàng nghìn Keyframe)
- Cảnh báo asset không quyền (sound 87304538225333/139985956189349/124829818510825 và 203785492) có từ trước, bỏ qua
