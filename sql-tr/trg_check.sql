CREATE OR REPLACE FUNCTION fn_validate_account_operation()
RETURNS TRIGGER AS $$
BEGIN
    IF OLD.status <> 'ACTIVE' AND NEW.balance <> OLD.balance THEN
        RAISE EXCEPTION 'Операция отклонена: счёт % имеет статус %', OLD.account_number, OLD.status;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_check_account_rules
BEFORE UPDATE ON accounts
FOR EACH ROW
EXECUTE FUNCTION fn_validate_account_operation();

CREATE OR REPLACE PROCEDURE transfer_funds(
    p_sender_acc VARCHAR(16),
    p_receiver_acc VARCHAR(16),
    p_amount NUMERIC(15, 2),
    p_description TEXT DEFAULT 'Перевод средств'
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_sender_id INTEGER;
    v_receiver_id INTEGER;
    v_sender_curr CHAR(3);
    v_receiver_curr CHAR(3);
    v_sender_balance NUMERIC(15, 2);
BEGIN
    IF p_amount <= 0 THEN
        RAISE EXCEPTION 'Сумма перевода должна быть строго больше нуля';
    END IF;

    IF p_sender_acc = p_receiver_acc THEN
        RAISE EXCEPTION 'Счёт отправителя и получателя не могут совпадать';
    END IF;

    PERFORM 1 FROM accounts
    WHERE account_number IN (p_sender_acc, p_receiver_acc)
    ORDER BY account_id
    FOR UPDATE;

    SELECT account_id, currency, balance
    INTO v_sender_id, v_sender_curr, v_sender_balance
    FROM accounts WHERE account_number = p_sender_acc;

    SELECT account_id, currency
    INTO v_receiver_id, v_receiver_curr
    FROM accounts WHERE account_number = p_receiver_acc;

    IF v_sender_id IS NULL OR v_receiver_id IS NULL THEN
        RAISE EXCEPTION 'Один из указанных счетов не найден в системе';
    END IF;

    IF v_sender_curr <> v_receiver_curr THEN
        RAISE EXCEPTION 'Ошибка валютного контроля: несовпадение валют (% и %)', v_sender_curr, v_receiver_curr;
    END IF;

    IF v_sender_balance < p_amount THEN
        RAISE EXCEPTION 'Недостаточно средств на счёте % (доступно: %)', p_sender_acc, v_sender_balance;
    END IF;

    UPDATE accounts SET balance = balance - p_amount WHERE account_id = v_sender_id;
    UPDATE accounts SET balance = balance + p_amount WHERE account_id = v_receiver_id;

    INSERT INTO transactions_log (sender_account_id, receiver_account_id, amount, status, description)
    VALUES (v_sender_id, v_receiver_id, p_amount, 'SUCCESS', p_description);
END;
$$;
