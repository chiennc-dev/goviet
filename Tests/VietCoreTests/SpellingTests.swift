import XCTest
@testable import VietCore

final class SpellingTests: XCTestCase {
    private func expectWords(
        _ words: String, valid: Bool = true,
        file: StaticString = #filePath, line: UInt = #line
    ) {
        for word in words.split(whereSeparator: { $0.isWhitespace }) {
            XCTAssertEqual(VietnameseSpelling.isPlausible(String(word)), valid,
                           "Unexpected spelling result for \(word)", file: file, line: line)
        }
    }

    func testEverydayWords() {
        expectWords("""
            Mình cần viết phần mềm gõ tiếng Việt trên máy tính này nè ní
            Tại sao cái mặc định nó chán quá vậy đừng có gạch chân nữa nhé
            Xin chào cả nhà hôm nay trời đẹp lắm cảm ơn bạn nhiều
            Đổi kiểu gõ bật tắt nhanh chế độ sửa lỗi chính tả chọn bảng mã
            Đất nước con người Hà Nội Sài Gòn Đà Nẵng Huế Cần Thơ
            ăn uống ngủ nghỉ ở đây không phải đâu muốn biết được hiểu rồi
            Tết đến xuân về chúng tôi chúc mừng năm mới hạnh phúc bình an
            ĐỪNG QUÊN VIẾT HOA Nguyễn Trường Phương Tuyết Ánh Diệu
            ơi ừ ạ ê ô ý ai ưa yêu yếu yến yên yết yếm oai ướt
            """)
    }

    func testComplexRimesAndToneStyles() {
        expectWords("""
            hòa hoà khóa khoá khỏe khoẻ thúy thuý tàu thuyền thuyết tuyển luyện
            khuất khuây khuâng khuếch khuỷu khuya khuynh huých huỵch huỳnh tuýp
            xoong voọc thoáng ngoáy ngoằn ngoèo loắt choắt ngoeo xoay oách
            xoăn hoành toét ngoạm nhuyễn ngoan choáng khoác khoang hoài
            nghiêng nghiền nghiện Nghĩa nghèo nghêu ngẫm ngửi nghe ghế ghi ghé
            thương hưởng ướp lướt vườn gươm hươu rượu mười cười bưởi ươm
            nương sớm muộn suối chuông chuột chuối cuốn cuốc buồm thuở huơ
            xây dựng giọng điệu phiếu khiếu nại bẫy chơi trêu liệu xiếc cứu
            """)
    }

    func testGiAndQu() {
        expectWords("""
            gì gìn già giả giấc giáo giày giữa giữ giúp giếng giết giêng giễu
            giận giới giục giọng giỏi giải giường giặt giấu giũa giành giật
            qua quá quảng quạt quần quấn quả quét quê quên quốc quở quỳnh
            quýt quít quỹ quỵt quạu quẹo quyên quyển quyết quyện quỷ quỵu
            """)
        expectWords("q qa qủa qúa qu qư gía gỉa gìa", valid: false)
    }

    func testCheckedEndings() {
        expectWords("các bạc cắt một đích sạch bếp gặp học việc tét tẹt")
        expectWords("""
            cac bàc cẳt môt đìch sãch bềp găp hoc viêc tet tẽt sảt
            """, valid: false)
        expectWords("ma má mạ mà mả mã an án ạn àn ản ãn")
    }

    func testInvalidSyllablesAndEnglish() {
        XCTAssertFalse(VietnameseSpelling.isPlausible(""))
        XCTAssertFalse(VietnameseSpelling.isPlausible("xin chào"))
        expectWords("""
            swift browser project search test hello function export email code
            print file save github telex google build text react paste server app
            ẃord prínt swìt brơser prọect helloo hello123 foo_bar xyz
            điệń tiễngs đẹpp nguyễn! a1 123 . 💻 đ ngh dd th
            cê cí ge gê ghà ngỉ nghà kả bạó áí ắ áchh kỉêngh tíngh hoíng
            """, valid: false)
    }

    func testUnicodeNormalizationAndCase() {
        for word in ["NGUYỄN", "TIẾNG", "ViỆT", "ĐƯỜNG", "khuỷu", "quốc", "nghiêng"] {
            XCTAssertTrue(VietnameseSpelling.isPlausible(word))
            XCTAssertTrue(VietnameseSpelling.isPlausible(word.decomposedStringWithCanonicalMapping))
        }
    }
}
