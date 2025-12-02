DELIMITER $$
-- ADQUIRENCIA UNION PAY INTERNATIONAL    # DE TRANSACCIONES            sp_adqupi_tra_2
CREATE PROCEDURE sp_adqupi_tra_2 (
    IN FechaInicio DATE, 
    IN FechaFin DATE      
)
BEGIN
    SELECT COUNT(DISTINCT op_secope)
    FROM DB_TC_ODS.adq_t_operac_diaria_op
    WHERE op_fecfac BETWEEN FechaInicio AND FechaFin
        AND op_codmar = '17'
        AND op_inddebcre IN ('1', '4', '5', '6')
        AND op_indnorcor = '0'
        AND (op_inderror = '' OR op_inderror IS NULL);
END$$
DELIMITER ;