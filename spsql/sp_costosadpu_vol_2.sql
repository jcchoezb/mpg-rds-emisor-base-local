DELIMITER $$
-- COSTO_FINANCIERO.ADPU    VOLUMEN DE FACTURACION ESTABLECIMIENTOS     sp_costosadpu_vol_2
CREATE PROCEDURE sp_costosadpu_vol_2 (
    IN FechaInicio DATE, 
    IN FechaFin DATE      
)
BEGIN
    SELECT
        SUM(
            CASE 
                WHEN OP.op_indnorcor = '1' THEN OA.oa_valorcons
                WHEN OP.op_indnorcor = '0' THEN -OA.oa_valorcons
                ELSE 0
            END
        ) AS diferencia
    FROM DB_TC_ODS.adq_t_operac_diaria_op OP
    LEFT JOIN DB_TC_ODS.adq_t_operac_diaria_oa OA
        ON OA.oa_secope = OP.op_secope
        AND OA.oa_refremori = OP.op_numrefrem
        AND OA.oa_reffacremori = OP.op_numreffacrem
    WHERE OP.op_fecfac BETWEEN FechaInicio AND FechaFin
        AND OP.op_inddebcre = '1'
        AND (OP.op_inderror = '' OR OP.op_inderror IS NULL)
        AND OP.op_indnorcor IN ('0', '1')
        AND OP.op_codmar = '17'
        AND OA.oa_indcompensa = '0'
        AND OA.oa_indajena = 'N'
        AND OA.oa_indlocal IN ('1', '6');
END$$
DELIMITER ;