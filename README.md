# Gõ Việt cho macOS

Bộ gõ tiếng Việt trên thanh menu macOS, hỗ trợ Telex, Telex gọn, VNI và VIQR. Gõ Việt chèn ký tự trực tiếp vào ứng dụng để tránh gạch chân khi ghép dấu. Bạn có thể dùng **Control + Shift** để chuyển Việt / Anh, tạo từ gõ tắt và chọn chế độ riêng cho từng ứng dụng.

## Tải và cài đặt

**[Tải Gõ Việt 1.0.1 cho macOS (ZIP, 1,57 MB)](https://github.com/chiennc-dev/goviet/releases/download/v1.0.1/GoViet-1.0.1-macOS-universal.zip)** · [Xem các bản phát hành](https://github.com/chiennc-dev/goviet/releases)

Gói Universal dành cho macOS 13 trở lên, gồm cả Apple Silicon và Intel. Giải nén tệp ZIP, kéo **Gõ Việt.app** vào **Applications** rồi mở ứng dụng. Bạn không cần cài Xcode.

Bản phát hành được ký cục bộ (ad hoc), chưa có chữ ký Developer ID hoặc chứng nhận notarization của Apple. Nếu macOS hiển thị cảnh báo, hãy đọc [hướng dẫn của Apple](https://support.apple.com/vi-vn/guide/mac-help/mh40616/mac). Chỉ mở và cấp quyền khi bạn tin cậy nguồn tải.

### Nâng cấp từ 1.0.0

Bản 1.0.1 sửa lỗi mất chữ khi gõ `as` → **á** và `chuaw` → **chưa** bằng Telex. Thoát Gõ Việt từ menu trước khi thay ứng dụng cũ trong **Applications** rồi mở bản mới.

Nếu ứng dụng báo **Chưa có quyền** dù công tắc Trợ năng đang bật, bấm **Mở Trợ năng**. Chọn riêng dòng **Gõ Việt**, bấm **−** để gỡ mục cũ, rồi bấm **+** và chọn lại **Gõ Việt.app** trong **Applications**. Bật công tắc và chờ vài giây. Khi biểu tượng **V** xuất hiện, hãy thử gõ trong TextEdit.

## Gõ lần đầu

1. Mở **Gõ Việt.app**. Giữ ứng dụng ở một vị trí cố định sau khi cấp quyền.
2. Thử gõ `Gox tieengs Vieetj` trong ô **Gõ thử**. Kết quả Telex là **Gõ tiếng Việt**. Ô này dùng được trước khi cấp quyền.
3. Bấm **Chọn ABC** nếu đang dùng Telex hoặc VNI của macOS. Có thể chọn ABC hoặc U.S. trực tiếp trên menu nguồn nhập. Nếu OpenKey, EVKey hoặc bộ gõ khác đang chạy, hãy tắt bộ gõ đó.
4. Bấm **Mở Trợ năng**. Trong **Cài đặt hệ thống › Quyền riêng tư & Bảo mật › Trợ năng**, bật **Gõ Việt**. Nếu chưa thấy tên, bấm **+** và chọn đúng tệp ứng dụng. Gõ Việt kiểm tra lại định kỳ. Nếu vẫn báo chưa kết nối, hãy thoát Gõ Việt rồi mở lại. Xem [hướng dẫn của Apple về quyền Trợ năng](https://support.apple.com/vi-vn/guide/mac-help/mh43185/mac).
5. Chọn **Telex** và **Unicode dựng sẵn**. Khi thấy **V** trên thanh menu, mở TextEdit và gõ thử `Tooi yeeu tieengs Vieetj`. Kết quả mong đợi là **Tôi yêu tiếng Việt**.

Bấm **V / E** hoặc nhấn rồi thả **Control + Shift** để đổi chế độ. Bấm chuột phải hoặc giữ Option khi bấm biểu tượng để đổi kiểu gõ, mở cài đặt hoặc thoát. Đóng cửa sổ chỉ ẩn bảng điều khiển. Dấu chấm than cho biết cần kiểm tra nguồn nhập hoặc quyền. Biểu tượng tạm dừng cho biết ứng dụng đang được bỏ qua.

## Gõ và sửa chữ

| Thao tác | Telex | VNI | VIQR |
|---|---|---|---|
| Sắc, huyền, hỏi, ngã, nặng | s f r x j | 1 2 3 4 5 | ' &#96; ? ~ . |
| ă â ê ô | aw aa ee oo | a8 a6 e6 o6 | a( a^ e^ o^ |
| ơ ư đ | ow uw dd | o7 u7 d9 | o+ u+ dd |
| Bỏ dấu thanh | z | 0 | 0 |
| Tiếng Việt | Tieengs Vieetj | Tie61ng Vie65t | Tie^'ng Vie^.t |

- **Telex gọn** giữ nguyên w, [ và ] đứng riêng. Telex đầy đủ có thể dùng chúng để gõ ư, ơ và ư.
- **Esc** trả lại chuỗi phím gốc của từ đang gõ. **Shift + Space** trả lại chuỗi phím và thêm khoảng trắng, đồng thời bỏ qua gõ tắt lần đó.
- **Dấu tự do** cho phép thêm dấu phụ sau phụ âm cuối. Ví dụ `tiengse` cho ra **tiếng**. Tắt tùy chọn này để gõ dấu phụ ngay sau nguyên âm.
- **Đặt dấu kiểu mới** đổi hòa, thúy, khỏe thành hoà, thuý, khoẻ.
- **Tự khôi phục** kiểm tra cấu trúc âm tiết khi kết thúc từ. Mặc định tắt vì có thể nhầm tên riêng, từ mượn hoặc tiếng lóng. Từ tiếng Anh gõ thành một âm tiết hợp lệ như `test` → **tét** có thể cần dùng Esc.
- **Phím chuyển** có thể đổi thành Option + Z, Control + Space hoặc tắt. Nếu Control + Space trùng phím đổi nguồn nhập của macOS, hãy chọn tổ hợp khác.

## Gõ tắt, ứng dụng và chuyển mã

Trong **Gõ tắt**, bật tính năng, nhập từ viết tắt (ví dụ `vn`) và cụm thay thế (**Việt Nam**), bấm **Thêm**. Gõ `vn` rồi nhấn Space, Return hoặc dấu câu. Phím VIQR dùng để đặt dấu được ưu tiên khi dùng VIQR. Từ viết tắt phân biệt hoa thường, dài tối đa 32 chữ cái ASCII hoặc chữ số. Cụm thay thế là văn bản một dòng, tối đa 256 đơn vị UTF-16.

Trong **Ứng dụng**, có thể ghi nhớ chế độ Việt / Anh theo ứng dụng hoặc thêm ứng dụng vào danh sách bỏ qua. Gõ Việt sẽ bỏ qua cả phím chuyển và gõ tắt trong các ứng dụng đó. Hữu ích với trò chơi, phần mềm điều khiển từ xa và trình soạn mã.

Trong **Chuyển mã**, chọn bảng mã nguồn và đích, dán văn bản rồi sao chép kết quả. Hỗ trợ Unicode dựng sẵn, Unicode tổ hợp, TCVN3 (ABC), VNI Windows và bỏ dấu. Chuyển đổi xử lý văn bản thuần. Phông cũ có thể hiển thị sai nếu máy thiếu phông. TCVN3 dùng phông riêng cho một số chữ hoa có dấu nên khi giải mã có thể mất chữ hoa. Đây là chuyển đổi ký tự hiển thị, không chuyển định dạng tệp Word hay phông chữ.

## Gạch chân và tương thích

Trong các trình soạn thảo như TextEdit và Ghi chú, Gõ Việt chọn phần cuối từ cần sửa rồi thay bằng chữ có dấu. Chẳng hạn, khi bạn gõ `w` sau `chua`, ứng dụng thay **ua** bằng **ưa**. Trong Terminal và một số ứng dụng dòng lệnh khác, Gõ Việt dùng phím xóa rồi chèn ký tự Unicode.

Ứng dụng không tạo vùng văn bản đang ghép dấu (marked text). Nếu thấy gạch chân liền, kiểm tra nguồn nhập có đang là Telex của macOS hay không. Gạch đỏ do kiểm tra chính tả của ứng dụng đích có thể vẫn xuất hiện. Có thể tắt tính năng đó trong trình soạn thảo nếu muốn.

Nếu trường nhập có tính năng tự điền, thay đổi con trỏ bất ngờ hoặc không nhận sự kiện Unicode, việc xóa và chèn lại có thể không khớp. Thử **Unicode dựng sẵn** và kiểm tra trong TextEdit trước. Nếu lỗi chỉ xảy ra trong một ứng dụng cụ thể, có thể tạm bỏ qua ứng dụng đó. Tránh bật hai bộ gõ cùng lúc.

## Quyền và dữ liệu

Quyền Trợ năng cho phép Gõ Việt nhận và sửa sự kiện bàn phím ở các ứng dụng khác. Chỉ bật quyền cho bản bạn tin cậy. Gõ Việt bỏ qua sự kiện khi macOS báo Secure Input đang bật. Bộ gõ xử lý tại máy, không có mã gửi dữ liệu qua mạng, không ghi nhật ký phím, không đọc nội dung tài liệu. Bộ đệm xử lý giữ tối đa 32 phím của từ hiện tại. Cài đặt, danh sách ứng dụng và bảng gõ tắt được lưu cục bộ bằng UserDefaults. Không nên lưu mật khẩu trong bảng gõ tắt. Cơ chế gõ không dùng clipboard. Công cụ chuyển mã chỉ truy cập clipboard khi bạn chọn dán hoặc sao chép.

Để ngừng sử dụng, tắt **Mở Gõ Việt khi đăng nhập** nếu đã bật, thoát từ menu, tắt quyền Trợ năng và chọn lại nguồn nhập mong muốn.

## Tự biên dịch từ mã nguồn và kiểm thử (tùy chọn)

Để tự biên dịch, bạn cần macOS 13 trở lên và Xcode có Swift 5.9 trở lên. Dự án viết bằng Swift, SwiftUI và AppKit, không có thư viện bên ngoài. Bản hiện tại đã được kiểm thử trên Apple Silicon.

Mở Terminal và chạy

```sh
git clone https://github.com/chiennc-dev/goviet.git
cd goviet
./Scripts/build.sh
open dist
```

Nếu đã [tải mã nguồn dạng ZIP](https://github.com/chiennc-dev/goviet/archive/refs/heads/main.zip), hãy giải nén, mở Terminal trong thư mục chứa `Package.swift` rồi chạy hai lệnh cuối. Khi Finder mở thư mục `dist`, kéo **Gõ Việt.app** vào **Applications**.

Script chạy kiểm thử, biên dịch Release theo kiến trúc máy hiện tại, tạo biểu tượng, đóng gói và ký cục bộ tại `dist/Gõ Việt.app`. Để bảo vệ bản cũ, script chỉ tạo ứng dụng ở đường dẫn chưa có sẵn. Có thể chỉ định một thư mục đích khác bằng đối số đầu tiên. Dùng `swift test` để chỉ chạy kiểm thử. Các kiểm thử sự kiện bàn phím tạo dữ liệu trong bộ nhớ, không gửi phím ra hệ thống.

Bản này ký ad hoc cho máy cục bộ, chưa có chứng nhận notarization của Apple. Khi đổi đường dẫn hoặc cài bản dựng mới, macOS có thể yêu cầu cấp quyền lại. Không cần tắt Gatekeeper hoặc SIP để biên dịch.

## Tài liệu tham khảo

- [Hướng dẫn UniKey](https://www.unikey.org/support/ukmanual.html) trình bày kiểu gõ, phím chuyển, gõ tắt và công cụ chuyển mã.
- [UniKey 4.6.2](https://www.unikey.org/version_4_6_2.html) mô tả kiểu Telex giản lược.
- [Bảng ký tự TCVN](https://en.wikipedia.org/wiki/VSCII#Encodings) và [VNI Windows](https://en.wikipedia.org/wiki/VNI#VNI_Encoding_(Windows/Unix)) được dùng để đối chiếu mã ký tự.
