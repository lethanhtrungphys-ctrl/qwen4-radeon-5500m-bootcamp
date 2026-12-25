# Chạy Qwen4-35B-A3B trên Radeon Pro 5500M với driver Boot Camp gốc (21.30)

[English](README.md)

MacBook Pro 16 inch 2019 cài Windows viết được khoảng 37 token/giây với mô hình 35B, dùng đúng driver của Apple. Không cần cài driver chỉnh sửa bên ngoài.

**Engine không phải của tôi.** Phần khó nhất là của [Keoian/shifter-windows-radeon-5500m](https://github.com/Keoian/shifter-windows-radeon-5500m) (Apache 2.0), tác giả thử với driver AMD 23.9.3. Kho này chỉ có bốn bản vá nhỏ để engine tính đúng trên driver 21.30 và ghi chép về tốc độ. Bản vá và bài viết làm cùng Claude (Anthropic), thử trên một máy.

## Máy bạn có gặp lỗi này không

- Card Radeon Pro 5500M (hoặc card RDNA1 khác), driver 21.30.45.22, chỉ có Vulkan 1.2
- Engine không chịu chạy, hoặc chạy mà ra NaN, ra chữ vô nghĩa

## Lỗi ở đâu

| Hiện tượng | Nguyên nhân trên driver 21.30 | Cách sửa |
|---|---|---|
| Không khởi động | Engine đòi Vulkan 1.3 | Dùng phần mở rộng tương ứng của 1.2, dựng shader cho 1.2 (bản vá 1) |
| Nhân ma trận ra NaN, số rác | Driver lờ yêu cầu nhóm 32, chạy nhóm 64 | Cho phép cỡ nhóm "varying", driver sẽ chạy 32 (bản vá 1) |
| Giải mã expert sai | `dotPacked4x8EXT(x, 0x01010101)` với hằng số viết thẳng chỉ cộng byte thấp nhất | Giấu hằng số khỏi trình biên dịch (bản vá 2) |

Lỗi thứ ba khó chịu nhất: không báo gì, chỉ ra số sai. Ai viết shader tính toán Vulkan cho driver này nên kiểm chỗ đó.

Hai bản vá thêm, không bắt buộc:

- **Bản vá 3** đọc danh sách chữ để đoán trước từ file. Danh sách có sẵn gần như toàn tiếng Anh. Dùng danh sách khoảng 10.000 token tiếng Việt hay gặp, viết văn tiếng Việt tăng từ 1,51 lên 2,09 token mỗi vòng. `make-draft-list.py` tạo danh sách từ một file chữ lớn bất kỳ (bản đơn giản, không phải đúng đoạn mã tôi dùng lúc đo).
- **Bản vá 4** ghi số lần dùng từng expert ra file (`ENGINE_PROFILE_OUT=file`), đúng dạng engine đọc làm expert profile.

## Cách dùng

Bản vá áp vào commit `e8e5141` của engine.

```sh
git clone https://github.com/Keoian/shifter-windows-radeon-5500m
cd shifter-windows-radeon-5500m
git checkout e8e5141
git apply /duong-dan/kho-nay/patches/*.patch
sh /duong-dan/kho-nay/build-shaders-vk12.sh
# không bắt buộc:
python /duong-dan/kho-nay/make-draft-list.py tokenizer.json van-ban.txt > build/mtp-list.txt
```

Sau đó dựng engine, tải mô hình (khoảng 27 GB) và mở máy chủ theo README của engine.

- Dựng shader cần `glslc` mới. Bản trong gói của Ubuntu báo `GL_EXT_integer_dot_product not supported`.
- `pip install "tokenizers<0.23"`: bản 1.0 bỏ một hàm mà máy chủ gọi.
- Muốn thử nhánh Vulkan 1.2 trên driver mới hơn: đặt `ENGINE_FORCE_VK12=1`.

## Tốc độ

MacBook Pro 16" 2019, i9-9980HK, RAM 32 GB, Radeon Pro 5500M 8 GB, Windows. Câu hỏi ngắn, tiếng Việt, token/giây:

| | Viết văn | Lập phép tính từng bước |
|---|---|---|
| Máy mát | 37 | 52 |
| Sau khoảng 3 phút, CPU tối đa 99 % | 30 | 40 |
| Sau khoảng 3 phút, CPU tối đa 100 % | 18 | 26 |
| Chạy liền 15 phút, 99 % | 20 | 26 |

Nạp mô hình mất 100 đến 150 giây. Đọc một ảnh khoảng 8 giây.

### Nóng là giới hạn chính, hạ 99 % thì đỡ

CPU và card dùng chung tản nhiệt. Hạ mức CPU tối đa xuống 99 % thì lúc nóng viết nhanh hơn hẳn:

```bat
powercfg /setacvalueindex scheme_current sub_processor PROCTHROTTLEMAX 99
powercfg /setactive scheme_current
```

Đổi lại phần mềm khác chậm đi: một nhân còn 55 %, mọi nhân còn 80 %. Không chạy mô hình thì đặt lại 100. Hạ 98 % không hơn 99 %.

## Mô hình cỡ này có dùng được không

Bộ 119 câu địa vật lý khó tiếng Việt của tôi, để mô hình làm một mình: đúng 100. `qwen3:8b` trên cùng máy đúng 72. Nó vẫn có lúc sai mà rất tự tin, nên số liệu phải kiểm bằng mã.

## Giới hạn

- Mới thử một máy, một bản driver. Ai chạy được hay không xin báo lại.
- Bản vá 1 có thêm rào chắn bộ nhớ ở cuối mỗi lượt gửi lệnh. Tôi thêm lúc dò lỗi, chưa kiểm có thật sự cần không.
- Đừng tạo vùng nhớ card trên 2 GB: tác giả engine thấy card bị treo. Bản vá 1 giữ giới hạn này.

## Giấy phép

Apache 2.0, giống engine. Xem [LICENSE](LICENSE).
