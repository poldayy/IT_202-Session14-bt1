USE RikkeiClinicDB;

DELIMITER //

CREATE PROCEDURE PayHospitalFee(IN p_patient_id INT, IN p_amount DECIMAL(18,2))
BEGIN
    -- Bước 1: Trừ tiền trong ví
    UPDATE Wallets SET balance = balance - p_amount WHERE patient_id = p_patient_id;

    -- Giả lập sự cố hệ thống bất ngờ xảy ra tại đây (Cúp điện, rớt mạng...)
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lỗi: Hệ thống gặp sự cố mạng đột ngột!';

    -- Bước 2: Giảm trừ công nợ (Lệnh này không kịp chạy)
    UPDATE Patient_Invoices SET total_due = total_due - p_amount WHERE patient_id = p_patient_id;
END //

DELIMITER ;

CALL PayHospitalFee(1, 100000.00);

SELECT * FROM Wallets WHERE patient_id = 1;
SELECT * FROM Patient_Invoices WHERE patient_id = 1;

-- Sự cố này đang vi phạm nghiêm trọng tính Atomicity (Tính nguyên tử) trong nguyên lý ACID
-- Tính chất này quy định một giao dịch phải được thực hiện theo nguyên tắc "All hoặc Nothing"

--  Xóa thủ tục cũ nếu tồn tại
DROP PROCEDURE IF EXISTS PayHospitalFee;

-- thủ tục mới
DELIMITER //

CREATE PROCEDURE PayHospitalFee(IN p_patient_id INT, IN p_amount DECIMAL(18,2))
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION 
	BEGIN
		ROLLBACK;
	END;

    -- Bắt đầu một khối Transaction thống nhất
    START TRANSACTION;

    -- Bước 1: Trừ tiền trong ví
    UPDATE Wallets 
    SET balance = balance - p_amount 
    WHERE patient_id = p_patient_id;

    -- Giả lập sự cố hệ thống bất ngờ xảy ra tại đây (Cúp điện, rớt mạng...)
    -- Lệnh này sẽ kích hoạt SQLEXCEPTION và làm cho t_error = TRUE
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Lỗi: Hệ thống gặp sự cố mạng đột ngột!';

    -- Bước 2: Giảm trừ công nợ
    UPDATE Patient_Invoices 
    SET total_due = total_due - p_amount 
    WHERE patient_id = p_patient_id;

    COMMIT;

END //

DELIMITER ;