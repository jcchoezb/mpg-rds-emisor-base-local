DELIMITER $$
-- NCTC000016.ADPU    # DE TRANSACCIONES CAPTURADAS POR POS     sp_nctc16adpu_trapos_2
CREATE PROCEDURE sp_nctc16adpu_trapos_2 (
    IN FechaInicio DATE, 
    IN FechaFin DATE      
)
BEGIN
    SELECT COUNT(1)
    FROM DB_TC_ODS.adq_t_operac_diaria_op OP
    LEFT JOIN DB_TC_ODS.adq_t_operac_diaria_oa OA 
        ON OA.oa_secope = OP.op_secope
        AND OA.oa_refremori = OP.op_numrefrem
        AND OA.oa_reffacremori = OP.op_numreffacrem
    LEFT JOIN DB_TC_ODS.adq_tc_t_operac_diaria_au AU
        ON OP.op_codent = AU.od_codent
        AND OP.op_centalta = AU.od_centalta
        AND OP.op_cuenta = AU.od_cuenta
    WHERE OP.op_fecfac BETWEEN FechaInicio AND FechaFin
        AND SUBSTRING(AU.od_modentdat, 4, 1) IN ('1', '2', '9')
        AND OP.op_inddebcre = '1'
        AND OP.op_codmar = '17'
        AND OA.oa_indlocal IN ('1', '6')
        AND OA.oa_indajena = 'N'
        AND OA.oa_tipocred IN ('2', '3')
        AND OP.op_indnorcor = '0'
        AND (OP.op_inderror = '' OR OP.op_inderror IS NULL);
END$$
DELIMITER ;