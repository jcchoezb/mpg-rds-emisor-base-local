DELIMITER $$
-- EMISION (COSTOS DE TECNOLOGIA)    # DE TRANSACCIONES                                     sp_emict_tra_2   
CREATE PROCEDURE sp_emict_tra_2 (
    IN FechaInicio DATE, 
    IN FechaFin DATE      
)
BEGIN
    SELECT COUNT(DISTINCT OP.op_secope)
    FROM emi_t_operacion_od OP
    WHERE OP.op_fecfac BETWEEN FechaInicio AND FechaFin
        AND OP.op_inddebcre = '1'
        AND OP.op_indnorcor = '0'
        AND OP.op_indmovanu = '0'
        AND OP.op_indret = '0';
END$$
DELIMITER ;