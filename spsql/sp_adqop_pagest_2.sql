DELIMITER $$
-- ADQUIRENCIA (COSTOS OPERATIVOS)    # DE PAGOS A ESTABLECIMIENTOS                 sp_adqop_pagest_2
CREATE PROCEDURE sp_adqop_pagest_2 (
    IN FechaInicio DATE, 
    IN FechaFin DATE      
)
BEGIN
    SELECT COUNT(1)
    FROM DB_TC_ODS.adq_tc_t_pag_comercio_fa
    WHERE pg_fecpago BETWEEN FechaInicio AND FechaFin
        AND pg_inddebcre = '1'
        AND pg_indnorcor = '0';
END$$
DELIMITER ;