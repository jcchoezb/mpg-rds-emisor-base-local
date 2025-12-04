
/****************************************************************************/
/*	Archivo:			pa_mpg_ccartera_vencida.sp                          */
/*	Motor de Base:		MYSQL                                                */
/*	Base de datos:		db_tc_ods_emi                                        */
/*	Aplicacion:			Migración CREDIMATIC                                         */
/*	Servidor: 			AWS                                          */
/*	Stored procedure:	pa_mpg_ccartera_vencida                              */
/*	Procesamiento:		BATCH                                         */
/*	Ult.ControlTarea:	GPR-6544                                       */
/*	Disenado por:		Iroute (Francisco Gomez)                                              */
/*	Fecha de escritura:	25/Ago/2025                                     */
/*	Ult.Referencia:		REF 1                                              */
/****************************************************************************/
/*						IMPORTANTE                                           */
/*	"Este programa es parte de los paquetes bancarios propiedad de           */
/*	BANCO BOLIVARIANO S.A.                                                   */
/*	Su uso no autorizado queda expresamente prohibido asi como               */
/*	cualquier alteracion o agregado hecho por alguno de sus                  */
/*	usuarios sin el debido consentimiento por escrito de la                  */
/*	Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante."          */
/****************************************************************************/
/*	PROPOSITO:	Consulta el detalle de la cartera vencida de una cuenta        */
/* asociada a una tarjeta (PAN) para un mes de proceso específico.                                                                                  */
/****************************************************************************/
/*	MODIFICACIONES:                                                          */
/****************************************************************************/
/*	REF  FECHA        AUTOR         	RATIONAL                             */
/*	1    25/Ago/2025 Iroute (Francisco Gomez)        GPR-6544                        */
/*	     Creación inicial del SP                                                                             */
/****************************************************************************/

USE db_tc_ods_emi;

-- Estructura Obligatoria.
DROP PROCEDURE IF EXISTS pa_mpg_ccartera_vencida;
DROP PROCEDURE IF EXISTS db_tc_ods_emi.pa_mpg_ccartera_vencida;

DELIMITER ;;
CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_ccartera_vencida( -- Nomenclatura: pa_mpg_ccartera_vencida (Consulta específica, Cartera Vencida)
    -- Parámetros de entrada (Prefijo e_)
    IN e_pan_tarjeta VARCHAR(22),
    IN e_mes_consulta VARCHAR(6)
)
BEGIN
    -- Declaración de variables
    DECLARE v_cuenta_asociada VARCHAR(12);
    DECLARE v_mensaje TEXT;
    
    -- Manejo de errores obligatorio (Estándar 4)
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
    END;

    -- Obtener cuenta asociada a la tarjeta (Estándar 4: SELECT INTO)
    SELECT
        mp_cuenta 
    INTO
        v_cuenta_asociada
    FROM
        emi_t_medio_pago_tarjeta
    WHERE
        mp_pan = e_pan_tarjeta;
        
    -- Si no existe cuenta asociada, retornar NULL
    IF v_cuenta_asociada IS NULL THEN
        SELECT 
            NULL AS `dias_vencidos`,
            NULL AS `capital_vencido`,
            NULL AS `interes_vencido`,
            NULL AS `total_vencido`,
            NULL AS `pagos_vencidos`
        LIMIT 1; -- Se usa LIMIT 1 para asegurar el retorno de una única fila con la estructura deseada
    ELSE

        -- Consulta de la cartera vencida
        SELECT
            -- Días Vencidos (Se mantiene la lógica original)
            (CASE 
                WHEN i_dias_vcdo_total > 0 AND i_dias_vcdo_total <= 30 THEN 30
                WHEN i_dias_vcdo_total > 30 AND i_dias_vcdo_total <= 60 THEN 60
                WHEN i_dias_vcdo_total > 60 AND i_dias_vcdo_total <= 90 THEN 90
                WHEN i_dias_vcdo_total > 90 AND i_dias_vcdo_total <= 120 THEN 120
                WHEN i_dias_vcdo_total > 120 AND i_dias_vcdo_total <= 150 THEN 150
                WHEN i_dias_vcdo_total > 150 AND i_dias_vcdo_total <= 180 THEN 180
                WHEN i_dias_vcdo_total > 180 AND i_dias_vcdo_total <= 210 THEN 210
                WHEN i_dias_vcdo_total > 210 AND i_dias_vcdo_total <= 240 THEN 240
                WHEN i_dias_vcdo_total > 240 AND i_dias_vcdo_total <= 270 THEN 270
                WHEN i_dias_vcdo_total > 270 AND i_dias_vcdo_total <= 300 THEN 300
                WHEN i_dias_vcdo_total > 300 AND i_dias_vcdo_total <= 330 THEN 330
                WHEN i_dias_vcdo_total > 330 AND i_dias_vcdo_total <= 360 THEN 360
                ELSE 360
            END) AS `dias_vencidos`,
            SUM(m_capital_vcdo) AS `capital_vencido`,
            SUM(m_int_rot_vcdo + m_int_dif_vcdo + m_int_mora_vcdo) AS `interes_vencido`,
            SUM(m_capital_vcdo + m_int_rot_vcdo + m_int_dif_vcdo + m_int_mora_vcdo + m_cost_ope_vcd + m_nd_terc_vcd + m_cos_comi_vcd + m_imp_vcd + m_ope_dvcd + m_nd_ter_dvcd + m_comi_dvcd) AS `total_vencido`,
            (CASE WHEN SUM(m_capital_vcdo + m_int_rot_vcdo) > 0 THEN COUNT(*) ELSE 0 END) AS `pagos_vencidos`
        FROM
            emi_m_deuda_rotativa
        WHERE
            i_num_cuenta = v_cuenta_asociada
            AND i_id_fec_proceso = e_mes_consulta
        GROUP BY 
            `dias_vencidos`;
    END IF;
END ;;
DELIMITER ;

-- Estructura Obligatoria.
GRANT EXECUTE ON PROCEDURE db_tc_ods_emi.pa_mpg_ccartera_vencida TO 'admin'@'%';