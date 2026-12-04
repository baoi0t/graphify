## Completed
- Kết nối Studio "Untitled RPG" (placeId 111629835902785) OK (12-03)
- Inventory v1+v2 (phím I, 5 tab, BagConfig, ShopService Bag/AddBagItem/UseItem)
- 3 nhân vật xong + playtest OK: Brawler (Võ Sư), Omni (Prism, 10 alien), Gunslinger (Cao Bồi; F ngắm-khóa thủ công, Range=400, vòng client 120)
- Phantom (Bóng Ma Ám Sát, tàng hình): code đủ server+client+HUD+Select 4 thẻ; playtest mới xác nhận menu/chọn/HP120/nội tại tự ẩn; CHƯA test M1 Phục Kích, Q, E, R, F, thấy người khác ẩn
- Hover nút skill → vùng phạm vi dưới chân (HudController RangeSpec/drawRange; trần 120 studs): Brawler xem OK; CHƯA xem Omni/Gunslinger/Phantom
- Hạ tầng mỗi nhân vật: Shared.Config.<X>Config, Server.Services.<X>Service (ctx dùng chung), Controllers.<X>Vfx, <X>Animations; sửa: ManaConfig+ManaService, ShopService.getBaseStats, CharacterService, CombatService (dash/select/dispatch/Init), VfxController, AnimationController, HudController.Apply<X>Loadout, OmniController.applyLoadout, SelectController (thẻ), ShopController

## In Progress
- (12-03 13:58) NHÂN VẬT THỨ NĂM "Chrono" (ClassId "Chrono", "Hộ Vệ Thời Gian"), ý tưởng thực thể hộ vệ đấm liên hoàn + ngưng đọng thời gian (nguyên bản, KHÔNG dùng tên/nhân vật JoJo)
- THIẾT KẾ CHỐT: HP160 AD26 Speed18 Crit10%. Thực thể "Hộ Thể" (mô hình mờ phía sau lưng, đấm theo đòn)
  - M1 4 đòn đấm nhanh, đòn 4 nặng + hất
  - Q Loạt Đấm Liên Hoàn (0.9s, ~12 nhát hình nón tầm 10)
  - E Bước Nhảy Thời Gian (lướt 20 studs tức thời + i-frame, kẻ bị chạm bị làm chậm 2s)
  - R Cú Đấm Xuyên Thấu (đường thẳng tầm 28, sát thương lớn, xuyên mọi mục tiêu)
  - F SIGNATURE "Thời Gian Ngưng Đọng": cầu bán kính 60 quanh người dùng, 5s; mọi thực thể trong cầu (quái, người chơi khác, đạn) bị ĐÓNG BĂNG (Anchored, WalkSpeed 0, animation AdjustSpeed 0, miễn nhiễm CC cũ); sát thương lên chúng KHÔNG áp ngay mà TÍCH TRỮ; hết 5s "Thời Gian Chuyển Động" → mỗi mục tiêu nhận toàn bộ sát thương tích trữ x1.5 một lần. Mana 90, CD 35s. Client: màn xám-sepia (ColorCorrection), cầu nở, kim đồng hồ, chữ "THỜI GIAN NGƯNG ĐỌNG"
  - Dash "Lướt Thực Thể" cd1.6. Mana: Q25 E25 R35 F90
  - Effect types dự kiến: ChStand{On}, ChPunch{Step,Heavy}, ChBarrage{Duration}, ChStep{From,To}, ChPierce{From,To}, ChFreeze{Phase=Start/Tick/Release,Radius,Duration,Position}, ChBurst{Target,Damage}
- Thứ tự làm: (1) ChronoConfig + ManaConfig/ManaService + ShopService.getBaseStats (2) ChronoService (server, có freezeState + damage tích trữ) (3) CharacterService + CombatService (4) ChronoVfx + ChronoAnimations + hook VfxController/AnimationController (5) HudController.ApplyChronoLoadout + OmniController nhánh Chrono (6) SelectController 5 thẻ (CARD_W ~190, x=10/205/400/595/790; viewport có thể phải thu nhỏ chữ) + ShopController (7) playtest, rồi quay lại playtest Phantom
- Việc nhỏ chưa làm: thẻ Omni bị cắt chữ nhãn "Boulderon • Cự Nhân Đá Cổ" (SelectController.setupOmniPreview, giảm TextSize 18→15)
- (12-03 18:5x) Việc phụ: KeyframeSequence R6 "Đấm móc phải" (8 keyframe, 0.72s, bộ quy tắc Extreme Joint Breaking) — code đã gửi trong chat (module ReplicatedStorage/R6_Uppercut_Right: build()/play(humanoid), helper T/H/A/L đổi trục R6). ĐÃ CHÈN Studio (12-03 23:4x) ReplicatedStorage/R6_Uppercut_Right, build() OK (8 keyframe, marker Hit). LƯU Ý: Enum.PoseEasingStyle KHÔNG có Quart/Quint (chỉ Linear/Constant/Elastic/Cubic/Bounce/CubicV2) → dùng Cubic. Require module sửa Source cần Clone (cache lỗi). TIẾP: test play trên rig R6 (Module.play(humanoid)), xem bằng mắt, chỉnh dấu trục nếu sai. Studio id 049d5f04-6707-4ca7-bb40-5f390963bf66 (12-03 23:3x)

- (12-04 07:5x) SỰ CỐ: Studio mất ModuleScript Controllers.AnimationController (infinite yield ở CombatController → mất HUD/animation). Đã khôi phục từ src\...\AnimationController.luau (có separateLimbs/combatOverlay), console hết lỗi. Chờ user xác nhận HUD/animation bằng mắt rồi mới 'Download a Copy'. Bài học: trước khi lưu luôn kiểm tra console không có 'Infinite yield'.
- (12-04 07:4x) ĐÃ CHÈN ReplicatedStorage/R6_VirtualR15 (solveVirtualR15Limb + Sequences Run/Crouch/Punch + build(name)/play(humanoid,name)), CHƯA TEST: TIẾP = Clone module → build('Run') kiểm lỗi, play trên rig R6, xem bằng mắt, chỉnh dấu trục (swing X/twist Y/abduct Z; tay trái lật X,Y). Studio id 049d5f04-6707-4ca7-bb40-5f390963bf66
- (12-03 23:5x) ĐANG LÀM: tài liệu đặc tả mới "Phantom R15-to-R6" (khớp ảo 2 đốt): tạo module ReplicatedStorage/R6_VirtualR15 với solveVirtualR15Limb(upperAngles: Vector3, lowerBendAngles: Vector3, virtualLength: number): CFrame (--!strict) + KeyframeSequence mẫu (Chạy/Chùng gối/Lấy đà-Tung đấm), easing Cubic (Quart/Quint không tồn tại). R6_Uppercut_Right chưa có hàm này.

## Next Step
- ĐÃ XONG (12-03 14:0x): ChronoConfig (Shared.Config, có Look/Combo/Dash/Skills Q Barrage/E Step/R Pierce/F Freeze; F: Radius60 Duration5 Windup0.6 StoreMult1.5 TickRate0.25) + ManaConfig (Chrono, GetCost)
- BƯỚC (1) XONG (12-03 14:1x): ManaService.GetCost + ShopService.getBaseStats đã có nhánh Chrono
- BƯỚC (2) XONG (12-03 14:2x, CHƯA PLAYTEST): Server.Services.ChronoService (HandleAction/ResetPlayer/Init(ctx), M1/Q/E/R/F). F: sau Windup 0.6s quét FindRadius mỗi 0.25s (cả kẻ mới vào vùng), freeze = Anchored + WalkSpeed/Jump 0 + AdjustSpeed(0) + ActionLockUntil+60 + attr ChFrozen; sát thương của Chrono lên mục tiêu đóng băng được TÍCH TRỮ (hàm deal nội bộ), hết 5s release → ctx.Deal(total x1.5). Attr: ChBusy, ChLastCombat, ChFrozen, ChSlowed. Lưu ý: sát thương từ người khác lên mục tiêu băng KHÔNG bị chặn (chỉ đòn của Chrono được tích trữ); chưa đóng băng projectile (FreezeProjectiles chưa làm)
  - Effect server→client: ChPunch{Character,Step,Count,Origin,Heavy}, ChBarrage{Character,Duration,Hits,Origin}, ChStep{Character,From,To}, ChPierce{Phase=Windup/Fire,Character,Origin|From,To,Windup,Range}, ChFreeze{Phase=Start/Tick/Hit/Target/Release/End,Character,Radius,Duration,Windup,Position,Remaining,Target,Stored,Damage,Count}, ChBurst{Target,Damage}
- ĐÃ XONG server (12-03 14:1x, chưa playtest) yêu cầu lãnh địa: ChDomain=true suốt giai đoạn đóng băng, gate() bỏ trừ mana, setCd() nhân DomainCooldownMult 0.35 (cả M1/Q/E/R), chặn bấm lại F khi đang trong lãnh địa. Hạn chế: cooldown ĐANG chạy lúc vào lãnh địa không bị rút ngắn; HUD cần nhãn "LÃNH ĐỊA" (làm ở bước HUD/VFX)
- YÊU CẦU MỚI (12-03 14:10): trong LÃNH ĐỊA THỜI GIAN (F đang chạy) Chrono KHÔNG tốn mana và chiêu hồi nhanh hơn (config F: DomainFreeMana, DomainCooldownMult=0.35; attr ChDomain; ChronoService.gate/setCd) → ghi chú HUD: hiển thị mana không trừ
- BƯỚC (3) XONG (12-03 14:2x): CharacterService (rig Chrono) + CombatService (require, dash, SelectCharacter, dispatch, Init) — chưa playtest
- BƯỚC (4a) XONG: Controllers.ChronoAnimations (ComputeLocomotion + ComputeAction: C_Punch1-4, C_Barrage, C_Step, C_Pierce, C_Freeze; ChFrozen → tư thế cứng) — CHƯA hook vào AnimationController
- TIẾP: (4b) ChronoVfx (+hook VfxController.HandleEffect + AnimationController hook ChronoAnimations); còn lại (4) (+hook VfxController.HandleEffect), ChronoAnimations (+hook AnimationController locomotion/action, mẫu PhantomAnimations) → (5) HudController.ApplyChronoLoadout + OmniController nhánh Chrono + nhãn LÃNH ĐỊA (attr ChDomain) → (6) SelectController 5 thẻ + ShopController → (7) playtest
- Lưu ý: script_grep bị trần 50 kết quả → dùng query hẹp (vd "PhantomService") hoặc script_read dải dòng

## Context / Constraints
- Studio id (đổi mỗi lần mở lại Studio; luôn list_roblox_studios): 3fcf007b-23e0-4646-9a08-9f0fdb152c38 (12-03 18:30)
- BƯỚC (4b) XONG 12-03 18:3x: Controllers.ChronoVfx (Punch/Barrage/Step/Pierce/Freeze/Burst + Hộ Thể + vùng cầu/đồng hồ/sepia CC); đã hook xong VfxController + AnimationController (bước 4 XONG, chưa playtest)
- BƯỚC (5) XONG 12-03 18:4x: HudController.ApplyChronoLoadout (+require ChronoConfig, Area Line/Circle) + OmniController.applyLoadout nhánh Chrono + nhãn LÃNH ĐỊA trong ChronoVfx (ChronoDomainTag)
- BƯỚC (6) XONG 12-03 18:5x: SelectController thẻ thứ 5 (x=990, container 1230, scale /1290, chronoPreview) + ShopController scaling Chrono
- BƯỚC (7) SMOKE TEST SERVER XONG 12-03 19:0x: chọn Chrono OK (HP160, Speed18, không lỗi Output); F đóng băng cả 2 dummy (ChFrozen), HP dummy giữ nguyên trong 5s, hết giờ bùng nổ (R+E ~ -231 HP trên dummy Heavy, đúng x1.5), ChDomain bật/tắt đúng. CHƯA kiểm bằng mắt: VFX (cầu/đồng hồ/sepia/Hộ Thể/nhãn LÃNH ĐỊA), animation, thẻ chọn nhân vật thứ 5, HUD hover vùng phạm vi, mana không trừ trong lãnh địa, cooldown nhanh
- YÊU CẦU MỚI (12-03 18:42): SỬA ANIMATION TẤT CẢ NHÂN VẬT: (a) khớp vai + khớp chân không bị dính vào thân/nhau (tăng dạng tay dạng ra lsz/rsz, háng hip lhz/rhz, chống xuyên) (b) animation đánh nhau kiểu Ultimate Battlegrounds (tư thế chiến đấu rộng chân, xoay hông/vai theo cú đấm, lao người khi M1, chân bước theo đòn). File: Controllers.AnimationController (+ Phantom/Chrono/Gunslinger/Omni Animations). Kế hoạch: chỉnh tập trung trong AnimationController (post-process tách khớp) + chỉnh BASE từng class
- ĐÃ XONG (12-03 19:2x) sửa animation toàn bộ trong AnimationController: separateLimbs() (vai +10°, háng +8° dạng ra, nhân qua applyPose cho MỌI pose kể cả Omni/Gunslinger/Phantom/Chrono/dummy) + combatOverlay() (mọi đòn/chiêu trừ Hit*/Dash/Transform/Morph: chân dẫn bước tới +24°, chân sau -14°, hạ thấp -0.14, lao tiến -0.22, nghiêng 5°, mở háng thêm 5°; chân dẫn đổi theo số cuối tên đòn). Smoke test 5 nhân vật không lỗi; ảnh Chrono: tay/chân đã tách. Hạn chế: chưa xem từng nhân vật khác bằng mắt; có thể chỉnh SHOULDER_SPREAD/HIP_SPREAD hoặc overlay nếu Omni/Gunslinger trông lạ; chưa làm animation riêng kiểu Ultimate Battlegrounds sâu hơn (ví dụ combo M1 mỗi class)
- (12-03 23:4x) Đã xem Brawler bằng mắt: tay/chân tách OK, tư thế chiến đấu ổn. Studio id hiện tại 049d5f04-6707-4ca7-bb40-5f390963bf66 (đã Stop Play)
- TIẾP: xem bằng mắt Omni/Gunslinger/Phantom/Chrono (start_stop_play true, chọn nhân vật bằng M, screen_capture) + test play R6_Uppercut_Right → rồi playtest Phantom (M1 Phục Kích, Q,E,R,F) + việc nhỏ thẻ Omni (cắt chữ Boulderon)
- Game "Anime Action RPG" v0.2.0; Luau, comment/log tiếng Việt (Omni*/Select* là --!nonstrict)
- Trang bị: ItemConfig (tối đa 4); BagConfig cho vật phẩm phụ
- Remote: ShopSync, ShopAction {Buy/Sell/UseItem/RequestSync}; CombatAction {M1/Dash/Skill/Transform/SelectCharacter/JudgeAim}; CombatEffect (server→client)
- Phím: B/G shop, I túi, M chọn nhân vật, T bánh xe alien, 1-0 biến hình, X về người, Q/E/R/F, Shift lướt
- Test: tọa độ chuột user_mouse_input = tọa độ GUI; dummy Heavy (7,3.75,-20), Normal (-7,3,-20); execute_luau require client tạo bản riêng; Studio kẹt Play → start_stop_play(false) trước khi sửa script
- Chưa lưu DataStore; chưa save_place; đường dẫn file dùng C:\Users\bao\Desktop\Roblox-Git (%USERPROFILE% không tự mở rộng)
