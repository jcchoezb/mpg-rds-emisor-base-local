-- 2025-03-25. Me comenta Miguel Neira que no se utilizó este SP
USE db_tarjeta_bb
CREATE PROCEDURE sp_elimina_castigadas
    @e_fecha_proceso DATE
AS
BEGIN
    SET ROWCOUNT 10000

    DELETE FROM db_tarjeta_bb..tc_castigadas_bb
    WHERE ca_fecha_proceso = @e_fecha_proceso

    WHILE @@ROWCOUNT > 0
    BEGIN
        DELETE FROM db_tarjeta_bb..tc_castigadas_bb
        WHERE ca_fecha_proceso = @e_fecha_proceso
    END

    SET ROWCOUNT 0
END
