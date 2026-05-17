USE rikkeiclinicdb;

DROP TRIGGER IF EXISTS AutoDeductWallet;

DELIMITER //

CREATE TRIGGER AutoDeductWallet
BEFORE INSERT ON Service_Usages
FOR EACH ROW
BEGIN
    DECLARE service_price DECIMAL(18,2);
    DECLARE wallet_balance DECIMAL(18,2);
    DECLARE wallet_status VARCHAR(20);

    -- Bước 1: Tra cứu đơn giá dịch vụ từ bảng Services
    SELECT price INTO service_price
    FROM Services
    WHERE service_id = NEW.service_id;

    -- Bước 2: Gán tự động đơn giá vào cột actual_price của dòng sắp chèn
    SET NEW.actual_price = service_price;

    -- Bước 3: Lấy thông tin số dư và trạng thái ví của bệnh nhân
    SELECT balance, status INTO wallet_balance, wallet_status
    FROM Wallets
    WHERE patient_id = NEW.patient_id;

    -- RÀNG BUỘC 1: Kiểm tra trạng thái ví (Thẻ khóa)
    IF wallet_status = 'Inactive' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Thất bại: Ví trả trước đang bị khóa';

    -- RÀNG BUỘC 2: Kiểm tra số dư ví (Cháy ví)
    ELSEIF wallet_balance < service_price THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Thất bại: Số dư ví không đủ để thanh toán';

    -- TRƯỜNG HỢP HỢP LỆ: Tiến hành trừ tiền trong ví điện tử
    ELSE
        UPDATE Wallets
        SET balance = balance - service_price
        WHERE patient_id = NEW.patient_id;
    END IF;
END //

DELIMITER ;

INSERT INTO Service_Usages (patient_id, service_id) VALUES (1, 1);

SELECT * FROM Wallets WHERE patient_id = 1;

SELECT * FROM Service_Usages WHERE patient_id = 1;

INSERT INTO Service_Usages (patient_id, service_id) VALUES (3, 1);

INSERT INTO Service_Usages (patient_id, service_id) VALUES (2, 1);