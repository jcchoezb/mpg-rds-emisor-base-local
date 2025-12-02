DELIMITER $$
-- TARJETA DE CREDITO (COSTOS OPERATIVOS)    # DE TRANSACCIONES                             sp_trjcrd_tra_2
CREATE PROCEDURE sp_trjcrd_tra_2 (
    IN FechaInicio DATE, 
    IN FechaFin DATE      
)
BEGIN
    SELECT COUNT(DISTINCT OP.op_secope)
    FROM emi_t_operacion_od OP
    LEFT JOIN emi_t_medio_pago_tarjeta MP
        ON MP.mp_codent = OP.OP_codent
        AND MP.mp_cuenta = OP.OP_cuenta
        AND MP.mp_pan = OP.OP_pan
    WHERE OP.op_fecfac BETWEEN FechaInicio AND FechaFin
        AND OP.op_tipofac IN ('202', '303', '333', '211', '212', '213', '214', '215')
        AND OP.op_indnorcor = '0'
        AND OP.op_indmovanu = '0'
        AND OP.op_indret = '0'
        AND OP.op_inddebcre = '1'
        AND MP.mp_codmar IN ('1', '2', '17', '31');
END$$
DELIMITER ;