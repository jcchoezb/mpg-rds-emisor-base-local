DELIMITER $$
-- TA00690000    VOLUMEN DE FACTURACION TH Y ESTABLECIMIENTOS       sp_ta0069_volest_3
CREATE PROCEDURE sp_ta0069_volest_3 (
    IN FechaInicio DATE, 
    IN FechaFin DATE, 
    IN Bin CHAR(6)
)
BEGIN
    SELECT COUNT(DISTINCT OP.op_impfac)
    FROM emi_t_operacion_od OP
    LEFT JOIN emi_t_medio_pago_tarjeta MP
        ON MP.mp_codent = OP.OP_codent
        AND MP.mp_cuenta = OP.OP_cuenta
        AND MP.mp_pan = OP.OP_pan
    LEFT JOIN emi_t_concep_eco CE
        ON CE.ce_codent = OP.OP_codent
        AND CE.ce_numorden = OP.OP_numorden
        AND CE.ce_cuenta = OP.OP_cuenta
        AND CE.ce_pan = OP.OP_pan
    WHERE OP.op_fecfac BETWEEN FechaInicio AND FechaFin
        AND OP.op_tipofac IN ('202', '303', '333', '211', '212', '213', '214', '215')
        AND OP.op_indnorcor = '0'
        AND LEFT(MP.mp_pan, 6) = Bin
        AND OP.op_indmovanu = '0'
        AND OP.op_indret = '0'
        AND OP.op_inddebcre = '1'
        AND OP.op_tipofac IN ('202', '303', '333', '211', '214', '215');
END$$
DELIMITER ;