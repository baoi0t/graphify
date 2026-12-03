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

## Next Step
- ĐÃ XONG (12-03 14:0x): ChronoConfig (Shared.Config, có Look/Combo/Dash/Skills Q Barrage/E Step/R Pierce/F Freeze; F: Radius60 Duration5 Windup0.6 StoreMult1.5 TickRate0.25) + ManaConfig (Chrono, GetCost)
- CÒN ở bước (1): ManaService (thêm nhánh Chrono, tìm chỗ nhắc "Phantom") + ShopService.getBaseStats (Chrono: HP160 AD26 Speed18 Crit0.10). Sau đó (2) ChronoService (đọc PhantomService làm mẫu ctx/HandleAction)

## Context / Constraints
- Studio id (đổi mỗi lần mở lại Studio; luôn list_roblox_studios): b4422a71-d6c3-4a1c-be80-9c884893d437
- Game "Anime Action RPG" v0.2.0; Luau, comment/log tiếng Việt (Omni*/Select* là --!nonstrict)
- Trang bị: ItemConfig (tối đa 4); BagConfig cho vật phẩm phụ
- Remote: ShopSync, ShopAction {Buy/Sell/UseItem/RequestSync}; CombatAction {M1/Dash/Skill/Transform/SelectCharacter/JudgeAim}; CombatEffect (server→client)
- Phím: B/G shop, I túi, M chọn nhân vật, T bánh xe alien, 1-0 biến hình, X về người, Q/E/R/F, Shift lướt
- Test: tọa độ chuột user_mouse_input = tọa độ GUI; dummy Heavy (7,3.75,-20), Normal (-7,3,-20); execute_luau require client tạo bản riêng; Studio kẹt Play → start_stop_play(false) trước khi sửa script
- Chưa lưu DataStore; chưa save_place; đường dẫn file dùng C:\Users\bao\Desktop\Roblox-Git (%USERPROFILE% không tự mở rộng)
