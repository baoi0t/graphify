## Completed
- Studio "Untitled RPG" (placeId 111629835902785); studio id đổi mỗi lần mở (hiện 224df178-e467-4353-83e4-c49a930c08e6) → luôn list_roblox_studios
- Inventory v1+v2 (phím I, BagConfig, ShopService)
- 5 nhân vật đủ code: Brawler, Gunslinger, Omni, Phantom, Chrono. Hạ tầng mỗi nhân vật: Shared.Config.<X>Config, Server.Services.<X>Service, Controllers.<X>Vfx, <X>Animations; HudController.Apply<X>Loadout, SelectController, ShopController
- "THỪA HƯỞNG SỨC MẠNH": giữ avatar R6 cá nhân, chọn nhân vật = mảnh ghép + hào quang (AlienMorph.ApplyOverlay), CharacterService
- Hệ di chuyển (mẫu Ultimate R6): Shift giữ=chạy, nhấp=Dash; C ngồi; Z bò; stamina ở <X>Config.Stamina; anim KFS trong ReplicatedStorage.AnimLibrary (RegisterKeyframeSequence runtime, CHỈ client local thấy)
- Omni X/revert khôi phục avatar; Chuột phải = Guard (Parry/Evade) cả 5 class, playtest OK
- Gunslinger V2 XONG: 2 tay 2 súng 12 viên (GsAmmoR/L), Q/E/F luân phiên R/L, anim G_Shot/G_ShotL/G_Reload, khăn vật lý Verlet (chỉ client local), skill dùng mana không trừ đạn
- LOCK-ON (phím O, wheel đổi mục tiêu) playtest OK
- THỂ LỰC kiểu Genshin: StaminaSystem = cung 1/4 đồng tâm crosshair (CONFIG.ArcStart/ArcSpan/DrainScale/RegenDelay), ẩn khi đầy. CHƯA xem mắt
- Chrono stand = rig R6 THẬT (ChronoVfx.buildR6Stand, Motor6D, HRP anchored, chỉ client); M1 ghim mục tiêu theo slot st.Step; Q ghim/lao ra trước nếu không có mục tiêu; 6 ảo ảnh tay mờ trễ 2/4/6 khung (st.Hist) bám 2 tay thật
- (12-07 chat 41) Ảo ảnh Q phóng ra trước VỪA PHẢI: hằng GHOST_REACH=0.75 (đầu ensureGhosts, ChronoVfx) × Rank(1-3) × xung nhịp đấm → tối đa ~2.25 studs. CODE XONG, chưa playtest console, chưa xem mắt
- Console lần playtest gần nhất sạch (chỉ cảnh báo asset không quyền đã biết)

## In Progress
- (12-07 chat 50) XONG CODE camera kiểu Elden Ring (CHƯA playtest console, chưa xem mắt): CameraController distance 13, MIN/MAX_DIST 8/20, SHOULDER X=2.0, clamp 5.5-23, pivot follow hAlpha=6/vAlpha=4.5 (cũ 20/13); HudController ẩn crosshair vĩnh viễn (Visible=false, giữ cung thể lực). Studio id 139653f7-fed6-4425-af22-e13831cc1bae (Edit). VIỆC TIẾP: start_play, kiểm console, user chỉnh số nếu trễ/xa quá.
- (12-07 chat 49b) USER YÊU CẦU CHỈNH Q Brawler (tham chiếu Jinichi Zenin): nắm đấm = 1.5x đầu (fistScale 0.8, Empowered 1.2), xuất phát sau lưng 25cm (z=+1.4 stud) đấm ra trước 1.5m (5.4 stud), 6 cú tản quanh thân (fistSlots), layer1 trắng+Highlight viền đen, layer2-3 ảo ảnh cam mờ, giữ 0.12s mới mờ. XONG CODE + playtest: console SẠCH, 14 model, khối nắm 1.92 stud, 4 Highlight. Studio id fd8e3c66-774e-401b-a2ff-aa93ab80bae5 (đang Play). CHƯA xem mắt: user bấm Q, chỉnh fistScale/fistSlots/độ mờ nếu cần.
- (12-07 chat 49) XONG CODE + playtest: Q Brawler = DƯ ẢNH NẮM ĐẤM KHỔNG LỒ kiểu stand (VfxController SkillVfx Q: spawnGiantFist/spawnQFists, fistScale=4 thường / 8 khi Empowered F, 3 lớp ảo ảnh trễ 0.04s, 6 cú luân phiên trái/phải, Model 'BrawlerGiantFist' Neon welded vào root, chỉ client). Bấm Q thật: 14 model sinh ra, console SẠCH. Studio id fd8e3c66-774e-401b-a2ff-aa93ab80bae5 (đang Play). CHƯA xem mắt: user bấm Q xem kích thước/độ mờ, chỉnh fistScale, startT, goal trong spawnGiantFist.
- Chưa xem bằng mắt: tia đạn súng trái, khăn vật lý, chạy/ngồi/bò/nhảy/rơi, VFX Guard, VFX/anim Omni+Chrono, cung thể lực, ảo ảnh Q Chrono (GHOST_REACH)
- Rủi ro: lock-on Lerp root.CFrame mỗi frame có thể chọi skill/Dash xoay riêng; strafe anim khi chạy ngang lúc lock; skill server đặt WalkSpeed tạm xung đột Crouching (đã hook BaseWalkSpeed)

## Next Step
- (12-07 chat 47) YÊU CẦU CHỜ: user muốn làm lại animation Brawler (Võ Sư Hỏa Quyền) giống Saitama trong video. Video KHÔNG đính kèm ở chat 47 → hỏi user gửi lại video (hoặc dùng phân tích Saitama TSB bên dưới: xoắn thân 50-70°, về thế thủ nhanh, cú cuối là đá, Q xoắn trái-phải). Brawler anim nằm ở AnimationController/PlayAction (M1 x4, Q/E/R/F). Làm SAU khi chạy thử CityScale.
- (12-07 chat 48) CityScale ĐÃ playtest: Brawler chọn OK, bắn F→Q→E→R, console SẠCH (chỉ cảnh báo asset đã biết). Studio id fd8e3c66-774e-401b-a2ff-aa93ab80bae5 (đang Play). VIỆC TIẾP: user xem mắt bán kính Q/E/R/F; rồi hỏi user gửi lại video Saitama để làm lại anim Brawler.
- (12-07 chat 47) ĐANG LÀM (code xong, đã playtest chat 48): F Brawler (Chân Khí Bùng Nổ) = cường hóa bản thể, nâng Q/E/R lên CẤP THÀNH PHỐ. Giả định: bán kính Nova F=120, R khi Overdrive=90, Q/E hộp to; sát thương giảm dần theo khoảng cách (50% ở mép). Config: BrawlerConfig.CityScale. Server: CombatService handleSkillQ/E/R/F (cờ Empowered = OverdriveUntil>os.clock()). Client: VfxController SkillVfx Q/E/F + GroundSlamImpact scale theo data.Radius/Empowered. VIỆC TIẾP: start_play, chọn Brawler, bấm F rồi Q/E/R trong 8s, kiểm console + user xem mắt; chỉnh bán kính nếu quá nặng.
- (12-07 chat 46) BOSS XONG: DummyService spec Boss_Wanderer "Quỷ Vương Hộ Pháp" (Scale 2.2, HP 4000, KB resist 0.9, Wander Center (25,0,15) R14 Speed 9; MoveTo ngẫu nhiên + vung chân; khớp hông đặt ở đỉnh chân cho mọi dummy). Đã đo: boss di chuyển ~10 studs/4s, console SẠCH. Chưa xem mắt. VIỆC TIẾP: user xem boss; muốn boss tấn công/đuổi người chơi thì làm tiếp (AI aggro, đòn đánh).
- (12-07 chat 46) + VỆT XÉ GIÓ TRẮNG: addWindTrail(part) trong ChronoVfx (Trail 2 Attachment ở đầu nắm); g.Trail cho mọi ghost, st.ArmTrails cho 2 tay stand (bật khi barrage/sincePunch<0.5, tắt khi ẩn/park). Console SẠCH, chưa xem mắt.
- (12-07 chat 46) XONG CODE: ChronoVfx.ensureGhosts thêm 20 ảo ảnh Scatter (10/tay, Ang/Rad/Spd quay quanh thân stand, mờ trễ) + vòng lặp ghost updateStands. Đã start_play, console SẠCH. Studio id afb83a12-b130-4f15-940e-38a9e902fef1 (đang Play). VIỆC TIẾP: user chọn Chrono (M), xem mắt Q (ORA ORA); chỉnh Rad/Spd/số lượng/độ mờ nếu quá rối.
- (12-07 chat 45) YÊU CẦU MỚI ƯU TIÊN: thêm NHIỀU dư ảnh nắm đấm xung quanh stand Chrono (ChronoVfx.ensureGhosts/st.Hist, mở rộng số ảo ảnh tay, tản quanh thân stand, mờ trễ theo nhịp đấm, giữ GHOST_REACH hợp lý, chỉ client). Làm xong → playtest console → user xem mắt.
- (12-07 chat 45 cũ) User gửi lại video Saitama TSB (cùng clip) yêu cầu anim Chrono giống video. Đã đối chiếu: ChronoAnimations (PUNCH_R/L/R2/HEAVY, C_Barrage dòng 150-232) ĐÃ khớp phân tích (xoắn thân, thu thủ, đá cuối, Q xoắn trái-phải). Studio đang Stop (không còn Play), chưa sửa gì thêm. VIỆC TIẾP: start_play, chọn Chrono (M), user xem mắt M1x4+Q rồi phản hồi chỗ lệch cụ thể (góc/thời gian) để chỉnh số F(...) tương ứng
- (12-07 chat 44) ĐÃ start_play + console SẠCH (không lỗi cú pháp ChronoVfx/ChronoAnimations, chỉ cảnh báo asset đã biết). Studio id afb83a12-b130-4f15-940e-38a9e902fef1. VIỆC TIẾP: user xem mắt Chrono M1x4 + Q (chọn Chrono bằng M, chờ ~5s); nếu chân đá (M1 thứ 4) ra SAU thì đổi dấu hông rhx trong ChronoVfx.updateStands (~dòng 523-570, biến kick: lean -32°, hông pside 80°, tay co 20°) và ChronoAnimations PUNCH_HEAVY
- (chat 42-43) ChronoAnimations đã sửa (PUNCH_R/L/R2 xoắn thân 44-72°, thu về thủ t=0.7; PUNCH_HEAVY = cú đá rp=-38, rhx=88; C_Barrage ngồi thấp xoắn ±46°) + updateStands khớp (yaw 55°/lean 16°). CHƯA xem mắt. Yêu cầu gốc: user gửi video tham khảo animation đấm SAITAMA bên TSB (clip 16s, nhân vật R6 từ camera sau-trên, đã xem bằng ffmpeg). CHỈNH động tác đấm Chrono (ChronoAnimations dòng ~150-230: PUNCH_R/PUNCH_L/PUNCH_R2/PUNCH_HEAVY/C_Barrage, hàm F(t,{rw,rp,ry,rz,np,nw,rsx,rsy,rsz,lsx,lsz,lhx,rhx,out}); đồng bộ stand ở ChronoVfx.updateStands: yaw/lean/th vai/hông). Gợi ý từ video:
  1) Mỗi cú đấm XOẮN THÂN mạnh ~50-70° về phía tay đấm (nhìn gần như nghiêng ngang), thân chúi tới, tay đấm duỗi thẳng ngang vai, tay kia thu sát sườn/ngực, chân sau chống lùi (bước ra trước).
  2) Giữa các cú: về tư thế thủ (khuỷu hơi mở, nắm đấm ngang eo) rất nhanh ~0.2-0.3s, KHÔNG đứng thẳng đơ.
  3) Cú cuối combo có CÚ ĐÁ: ngả thân ra sau ~30-45°, 1 chân vung ngang/lên cao (hông khép/mở ~80-90°), 2 tay co về ngực.
  4) Q liên hoàn: thân xoắn trái-phải rất nhanh, 2 nắm đấm bắt chéo trước ngực/mặt hướng về trước (nắm đấm to, chồng nhau), hơi ngồi thấp.
  Lưu ý: phân tích từ khung 8-10fps độ phân giải thấp; nếu cần chính xác hơn tách 30fps từng cú. Sau khi sửa: playtest console rồi user xem mắt M1 x4 + Q
- Sao lưu (user): File->Download a Copy game.rbxl vào Desktop\Roblox-Git, nhắn 'Đã lưu' để chạy sync.bat
- Mở rộng nếu muốn: áp 2-tay/giới hạn khớp vai cho skill Gunslinger R (dynamite), bán aimbot (AimAssist={Cone,MaxCorrect,Range}); công tắc R6/R15 chưa làm; publish KFS thật để người chơi khác thấy anim; chuột phải nâng cao: parry phản đòn thật, tốn stamina/mana

## Context / Constraints
- Game "Anime Action RPG" v0.2.0; Luau, comment/log tiếng Việt (Omni*/Select* là --!nonstrict)
- Trang bị: ItemConfig (tối đa 4); BagConfig vật phẩm phụ
- Remote nằm ở ReplicatedStorage.Remote: ShopSync, ShopAction {Buy/Sell/UseItem/RequestSync}; CombatAction {M1/Dash/Guard/Skill/Transform/SelectCharacter/JudgeAim}; CombatEffect (server→client). Dummy: Workspace.World.Dummies (TrainingDummy_Normal -7,3,-20; _Heavy 7,3.7,-20), spawn ở (0,0.5,0)
- Phím: B/G shop, I túi, M chọn nhân vật, T bánh xe alien, 1-0 biến hình, X về người, Q/E/R/F, Chuột phải=Guard, O khóa mục tiêu (wheel đổi), Shift nhấp=lướt/giữ=chạy, C ngồi, Z bò
- Test: Client execute_luau fire CombatAction {Action="SelectCharacter",ClassId="X"}, chờ ~5s sau start_play; user_keyboard_input/user_mouse_input cho phím/wheel (cần moveTo trước khi scroll). BẪY: require() trong execute_luau tạo BẢN MODULE RIÊNG, không phản ánh game thật → test bằng input thật hoặc đo thuộc tính thật (Humanoid, C0, attr)
- Sửa script bằng multi_edit (không .Source khi script đang mở), kiểm cú pháp loadstring; Studio kẹt Play → start_stop_play(false) trước khi sửa
- script_grep trần 50 kết quả, không dùng ký tự '(' trong query; không WaitForChild vô hạn trong test
- Trục R6: Hip/Shoulder Z=tiến/lùi, X=ngang; Root joint Y=lùi/tiến, Z=lên/xuống
- Trước khi lưu: kiểm console không có 'Infinite yield'; chưa lưu DataStore; đường dẫn tuyệt đối C:\Users\bao\Desktop\Roblox-Git
- Cảnh báo asset không quyền (sound 87304538225333/139985956189349/124829818510825, 203785492) có từ trước, bỏ qua
- KHÔNG dump cả cây folder mẫu (Dummy hàng nghìn Keyframe)
