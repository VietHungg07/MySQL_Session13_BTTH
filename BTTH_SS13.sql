-- Phần A: Phân tích kiến trúc Trigger
/*
Loại trigger: BEFORE INSERT
	dùng BEFORE để: kiểm tra trạng thái ví có bị khóa không, kiểm tra số dư có đủ thanh toán không, tự động gán giá dịch vụ vào actual_price, chặn giao dịch nếu có lỗi
	các bước kiểm tra trên đều phải kiểm tra trước khi dữ liệu được lưu vào database để tránh dữ liệu sai nếu dùng after thì thêm dữ liệu vào mới kiểm tra lỗi
Các biến cục bộ
	in_price - Dùng để lưu giá dịch vụ lấy từ bảng Services
    in_balance - Dùng để lưu số dư ví hiện tại của bệnh nhân.
    in_status - Dùng để lưu trạng thái ví (Active hoặc Inactive) nhằm kiểm tra ví có bị khóa hay không
*/

USE RikkeiClinicDB;

DELIMITER //

CREATE TRIGGER AutoDeductWallet
BEFORE INSERT ON Service_Usages
FOR EACH ROW
BEGIN
    DECLARE in_price DECIMAL(18,2);
    DECLARE in_balance DECIMAL(18,2);
    DECLARE in_status VARCHAR(20);
    
    SELECT price INTO in_price
    FROM Services
    WHERE service_id = NEW.service_id;
    
    SET NEW.actual_price = in_price;
    
    SELECT balance, status INTO in_balance, in_status
    FROM Wallets
    WHERE patient_id = NEW.patient_id;
    -- Kiểm tra ví bị khóa
    IF in_status = 'Inactive' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Thất bại: Ví trả trước đang bị khóa';
    END IF;
    
    IF in_balance < in_price THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Thất bại: Số dư ví không đủ để thanh toán';
    END IF;

    UPDATE Wallets
    SET balance = balance - in_price
    WHERE patient_id = NEW.patient_id;
END //

DELIMITER ;
-- kiểm thử 
-- Giao dịch hợp lệ (Ví có tiền, trạng thái Active). Kèm lệnh SELECT kiểm tra bảng Wallets để chứng minh tiền đã bị trừ.
INSERT INTO Service_Usages(patient_id, service_id)
VALUES (1,1);

SELECT * FROM Wallets
WHERE patient_id = 1;
-- Thẻ khóa (Bệnh nhân có ví trạng thái Inactive)
INSERT INTO Service_Usages(patient_id, service_id)
VALUES (3,1);
-- Cháy ví (Bệnh nhân có số dư 50k, đòi khám dịch vụ 200k)
INSERT INTO Service_Usages(patient_id, service_id)
VALUES (2,1);