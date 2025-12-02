DELIMITER $$
-- TARJETA CTA. CORPORATIVA    # DE TARJETAS EMITIDAS   sp_trjctacor_tremit_2
CREATE PROCEDURE sp_trjctacor_tremit_2 (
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
    WHERE MP.mp_inddebcre = '1'
        AND (PC.pc_fecenvest BETWEEN FechaInicio AND FechaFin OR PC.pc_fecultren BETWEEN FechaInicio AND FechaFin)
        AND PC.pc_fecrecest IS NULL
        AND LEFT(MP.mp_pan, 6) = '404808';
END$$
DELIMITER ;