DELIMITER $$
-- TA00140000    # DE TARJETAS ACTIVAS      sp_ta0014_taract_3
CREATE PROCEDURE sp_ta0014_taract_3 (
    IN FechaInicio DATE, 
    IN FechaFin DATE, 
    IN Bin CHAR(6)
)
BEGIN
    SELECT COUNT(DISTINCT OP.op_pan)
    FROM emi_t_operacion_od OP
    LEFT JOIN emi_t_concep_eco CE
        ON CE.ce_codent = OP.OP_codent
        AND CE.ce_numorden = OP.OP_numorden
        AND CE.ce_cuenta = OP.OP_cuenta
        AND CE.ce_pan = OP.OP_pan
    WHERE OP.op_fecfac BETWEEN FechaInicio AND FechaFin
        AND LEFT(OP.op_pan, 6) = Bin
        AND OP.op_tipofac = '502'
        AND (
            (OP.op_indnorcor = '0' AND OP.op_indmovanu = '0' AND OP.op_indret = '0')
            OR (OP.op_indmovanu = '1' OR OP.op_indret = '1' OR OP.op_indincest = 'S')
        )
        AND OP.op_inddebcre IN ('1', '4', '5', '6')
        AND CE.ce_codconeco = '500035';
END$$
DELIMITER ;