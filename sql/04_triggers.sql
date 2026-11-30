-- Trigger: impede saída maior que o saldo do lote (o estoque nunca fica negativo)

CREATE OR REPLACE FUNCTION fn_valida_saldo()
RETURNS TRIGGER AS $$
DECLARE
    saldo_atual INTEGER;
BEGIN
    -- 1) Só valida saídas; entradas passam direto
    IF NEW.tipo IN ('saida_venda', 'saida_avaria') THEN

        -- 2) Busca o saldo do lote na view (já inclui COALESCE: lote sem movimento = 0)
        SELECT saldo INTO saldo_atual
        FROM vw_saldo_por_lote
        WHERE id_lote = NEW.id_lote;

        -- 3) Se a saída é maior que o saldo, barra a inserção
        IF NEW.quantidade > saldo_atual THEN
            RAISE EXCEPTION 'Saldo insuficiente no lote %: saldo %, saída solicitada %',
                NEW.id_lote, saldo_atual, NEW.quantidade;
        END IF;
    END IF;

    -- 4) Libera a gravação da linha
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Recria o trigger sem erro se ele já existir
DROP TRIGGER IF EXISTS tr_valida_saldo ON movimentacao_estoque;

CREATE TRIGGER tr_valida_saldo
BEFORE INSERT ON movimentacao_estoque
FOR EACH ROW
EXECUTE FUNCTION fn_valida_saldo();