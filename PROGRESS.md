## Completed
- Studio "Untitled RPG" (placeId 111629835902785); studio id đổi mỗi lần mở (hiện a5e6754e-70a4-462c-9140-8a750c93786d) → luôn list_roblox_studios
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
- (12-12 chat 68) PHANTOM = "Sát thủ cổ đại 10.000 năm" kiểu Assassin's Creed (prompt user). ĐÃ VIẾT + PLAYTEST (console sạch):
  * PhantomConfig: Stealth {PassiveDelay 3s, AfterKillDelay 0.6, PassiveAlpha 0.85, AbsoluteAlpha 1, SpeedBonus 0.12}, StealthCritMult 1.6, BackstabMult 2.5; Combo 4 đòn (Cắt Cổ Họng/Đâm Sườn/Rạch Gân Khoeo slow 30% 1.5s/Đâm Điểm Mù bleed 4s); Skills Q Lướt Bóng, E Bom Khói, R Phi Đao Độc, F Lưỡi Hái Ngàn Năm. MAP PHÍM: Q=Shadow Blink, E=Smoke Bomb, R=Phi đao, F=Ultimate (không Z/X/C/V vì Z bò, C ngồi, X về người)
  * PhantomService (viết mới; bản cũ backup ServerStorage.PhantomService_Backup): nội tại Passive/Absolute, backstab, slow (SlowUntil), DOT bleed/poison (TakeDamage), Q hồi 50% CD khi mục tiêu quay lưng, E vùng khói 4s slow 35%, R 3 phi đao quạt 16° hitscan server, F hunter 8s: M1 tự lướt xuyên (góc ANGLES) + nhát thứ 4 plunge từ trên không
  * PhantomAnimations viết lại (bản cũ ServerStorage.PhantomAnimations_Backup): P_Slash1-4, P_Appear(blink stab), P_Smoke, P_Throw, P_Air, P_Vanish; ánh xạ trục ĐÚNG (armCF/legCF/rootCF/neckCF). Đo thật: tay vươn tới 1.3-1.8 stud so Torso, luân phiên phải/trái/phải/phải đúng
  * PhantomVfx: ghost alpha theo Level, 4 vệt chém, handler PhCrit/PhStatus/PhTick/PhSmoke/PhKnives/PhKnifeHit/PhDash/PhReveal/PhRequiem; HudController + ShopController đã sửa lỗi format nil
  * 8 KeyframeSequence: ServerStorage.AncientAssassin_Animations (Idle, Walk_Stealth, M1_Slash1, M1_Stab2, M1_BackstepCut3, M1_Execution4, Skill_Assassinate_Air, Skill_ThrowKnives; marker 'Hit'; Pose easing Cubic vì Roblox không có Quart). Script gốc: Roblox-Git\AncientAssassin_Animations.luau
  * CHƯA: user xem mắt nhịp/pose thật (Play, chọn Phantom, M1 x4/Q/E/R/F); chưa xem VFX khói/phi đao bằng mắt; SelectController Desc thẻ Phantom còn văn bản cũ (dòng ~469); idle/walk chưa dùng KFS (dùng procedural PhantomAnimations)
- (12-11 chat 67) Chrono Star Platinum M1 5 đòn (ChronoStandAnims, ChronoVfx.updateStands, ChronoConfig.Combo 5, C_Punch1..5): đã viết+playtest console sạch, CHƯA xem mắt; chỉnh STAND_PIN (ChronoVfx) nếu tay xuyên/thiếu tầm; IdleFade=3s
- (12-10 chat 64-66) Chrono Q C_Barrage Ora Ora (barragePose avatar + bShoulder stand, reach 2.3-3.3 stud): đã viết, CHƯA xem mắt
- (12-08 chat 56-62) Dash theo class (Slide/Roll/Flash), VFX nhiều lớp, punchPose Brawler 24 frame, M1_3 đá quét: đã viết, CHƯA xem mắt đầy đủ
- (chat 55) Lock-on Y quay giật: đã sửa AutoRotate/LockOnActive, CHƯA playtest
- Rủi ro: lock-on Lerp root.CFrame mỗi frame (CameraController ~dòng 398) → Roll lộn không theo hướng đi khi khóa; Flash tốc độ cao có thể xuyên tường mỏng

## Next Step
- User chạy Play, chọn Phantom (M), xem mắt: Idle side-stance, đi khom, M1 x4 (đòn 4 giữ 3 frame), Q/E/R/F; báo chỉnh (tầm tay, tốc độ, màu VFX, số sát thương)
- Nếu user duyệt Phantom: cập nhật Desc thẻ chọn nhân vật; cân nhắc gắn KFS vào AnimLibrary nếu muốn dùng thay procedural
- Rồi quay lại các mục "CHƯA xem mắt" của Chrono/Brawler/Dash/Lock-on
- Sao lưu (user): File->Download a Copy game.rbxl vào Desktop\Roblox-Git, nhắn 'Đã lưu' để chạy sync.bat

## Context / Constraints
- Game "Anime Action RPG" v0.2.0; Luau, comment/log tiếng Việt (Omni*/Select* là --!nonstrict)
- Trang bị: ItemConfig (tối đa 4); BagConfig vật phẩm phụ
- Remote ở ReplicatedStorage.Remote: ShopSync, ShopAction; CombatAction {M1/Dash/Guard/Skill/Transform/SelectCharacter/JudgeAim}; CombatEffect (server→client). Dummy: Workspace.World.Dummies (Boss_Wanderer, TrainingDummy_Heavy/Normal)
- Phím: B/G shop, I túi, M chọn nhân vật, T bánh xe alien, 1-0 biến hình, X về người, Q/E/R/F, Chuột phải=Guard, Y khóa mục tiêu, Shift nhấp=lướt/giữ=chạy, C ngồi, Z bò
- Test: Client execute_luau fire CombatAction {Action="SelectCharacter",ClassId="X"}, chờ ~5s sau start_play; client teleport root cần wait >=0.7s để server đồng bộ vị trí rồi mới đánh. BẪY: require() trong execute_luau tạo BẢN MODULE RIÊNG
- Sửa script bằng multi_edit (Edit mode; không .Source khi script đang mở); Studio kẹt Play → start_stop_play(false) trước khi sửa. script_read dùng end_line_one_indexed_inclusive
- script_grep trần 50 kết quả, không dùng '(' trong query; không WaitForChild vô hạn trong test
- TRỤC R6 ĐO THẬT (C0 mặc định, AnimationController: C0 = base*pose). Vai/Hông Angles: Z+ = vung TIẾN (phải) / LÙI (trái, dùng -Z); X+ = KHÉP vào (X- = dang ra); Y = quét ngang quanh trục đứng. Root/Neck Angles: X+ = chúi/cúi, Y+ = nghiêng trái (roll), Z+ = QUAY TRÁI (yaw). Root translate: local Y = world Z (âm = tiến), local Z = lên. Vai translate: X = tiến (+X phải / -X trái), Z = ra ngoài, Y = lên. (Ghi chú cũ 'Shoulder X dương = đưa tới trước' là SAI.)
- Tránh CFrame.lookAt khi điểm nhìn trùng vị trí (NaN → nhân vật bay 1e6)
- Trước khi lưu: kiểm console không có 'Infinite yield'; chưa lưu DataStore; đường dẫn tuyệt đối C:\Users\bao\Desktop\Roblox-Git
- Cảnh báo asset không quyền (sound 87304538225333/139985956189349/124829818510825, 203785492) có từ trước, bỏ qua
- KHÔNG dump cả cây folder mẫu (Dummy hàng nghìn Keyframe)
- AnimationController.computeLocomotionPose KHÔNG được gọi (code chết); locomotion thật ở StarterCharacterScripts.Animate
- Dash server: CombatService.handleDash (LinearVelocity MaxForce 65000 qua applyVelocityImpulse); client: VfxController nhánh "DashVfx" (Omni dùng "OmniDash")
