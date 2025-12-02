DELIMITER $$
-- ADQUIRENCIA (COSTOS OPERATIVOS)    # DE TARJETAS ACTIVAS             sp_adqop_trjact_2
CREATE PROCEDURE sp_adqop_trjact_2 (
    IN FechaInicio DATE, 
    IN FechaFin DATE      
)
BEGIN
    SELECT COUNT(DISTINCT op_pan)
    FROM DB_TC_ODS.adq_t_operac_diaria_op
    WHERE op_fecfac BETWEEN FechaInicio AND FechaFin
        AND op_inddebcre IN ('1', '4', '5', '6')
        AND op_indsitrem IN ('F', 'L', 'P', 'R', 'Z')
        AND op_indnorcor = '0'
        AND (op_inderror = '' OR op_inderror IS NULL);
END$$
DELIMITER ;