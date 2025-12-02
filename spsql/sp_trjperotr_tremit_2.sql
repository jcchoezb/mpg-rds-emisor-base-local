DELIMITER $$
-- TARJETA PERSONALES OTROS    # DE TARJETAS EMITIDAS       sp_trjperotr_tremit_2
CREATE PROCEDURE sp_trjperotr_tremit_2 (
    IN FechaInicio DATE, 
    IN FechaFin DATE
)
BEGIN
    SELECT COUNT(DISTINCT(MP.mp_pan))
    FROM emi_t_medio_pago_tarjeta MP
    LEFT JOIN emi_t_plastico_cuenta PC
        ON MP.mp_codent = PC.pc_codent
        AND MP.mp_centalta = PC.pc_centalta
        AND MP.mp_cuenta = PC.pc_cuenta
	LEFT JOIN emi_t_cuenta_medio_pago CU
        ON MP.mp_codent = CU.cu_codent
        AND MP.mp_centalta = CU.cu_centalta
        AND MP.mp_cuenta = CU.cu_cuenta
    WHERE MP.mp_codmar = '31'
        AND MP.mp_inddebcre = '1'
        AND (PC.pc_fecenvest BETWEEN FechaInicio AND FechaFin OR PC.pc_fecultren BETWEEN FechaInicio AND FechaFin)
        AND PC.pc_fecrecest IS NULL
        AND CU.cu_indctaemp = '0';
END$$
DELIMITER ;