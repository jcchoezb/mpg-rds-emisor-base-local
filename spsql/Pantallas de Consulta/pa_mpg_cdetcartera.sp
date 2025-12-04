/****************************************************************************/
/*	Archivo:			pa_mpg_cdetcartera.sp                                  */
/*	Motor de Base:		MYSQL                                                */
/*	Base de datos:		db_tc_ods_emi                                        */
/*	Aplicacion:			Migración CREDIMATIC                                         */
/*	Servidor: 			AWS                                          */
/*	Stored procedure:	pa_mpg_cdetcartera                              */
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
/*	PROPOSITO:	Consulta el saldo total y el detalle de la cartera          */
/* (capital, intereses, mora, sobregiro) para una tarjeta y un mes específicos.                                                                                  */
/****************************************************************************/
/*	MODIFICACIONES:                                                          */
/****************************************************************************/
/*	REF  FECHA        AUTOR         	RATIONAL                             */
/*	1    25/Ago/2025 Iroute (Francisco Gomez)        GPR-6544                        */
/*	     Creación inicial del SP                                                                          */
/****************************************************************************/

USE db_tc_ods_emi;

-- Estructura Obligatoria.
DROP PROCEDURE IF EXISTS pa_mpg_cdetcartera;
DROP PROCEDURE IF EXISTS db_tc_ods_emi.pa_mpg_cdetcartera;

DELIMITER ;;
CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_cdetcartera( -- Nomenclatura: pa_mpg_cdetcartera (Consulta, Detalle Cartera)
    -- Parámetros de entrada (Prefijo e_)
    IN e_pan_tarjeta VARCHAR(22),
    IN e_mes_consulta INT
)
BEGIN
    -- Declaración de variables
    DECLARE v_mensaje TEXT;

    -- Manejo de errores obligatorio (Estándar 4)
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
    END;

    -- Lógica principal del SP
    SELECT
        t2.m_sald_act_rot AS SaldoTotal,
        t2.m_capital_rotativo AS CapitalRotativo,
        t2.m_capital_x_vcer AS CapitalDiferido,
        t2.m_int_rot_mes AS InteresCorriente,
        t2.m_int_mora_mes AS InteresDeMora,
        t2.m_int_dif_mes AS InteresDiferido,
        t2.m_a_pend_dif AS ExigiblesDiferidos,
        t2.m_deuda_vencida AS MoraTotal,
        (t3.m_cost_ope_xvcr + t3.m_cos_oper_dxvcr) AS GastosOperativos,
        t2.m_sobregiro AS Sobregiro
    FROM
        emi_t_medio_pago_tarjeta AS t1
    INNER JOIN -- Uso de INNER JOIN
        emi_m_cartera_diaria AS t2
        ON t1.mp_cuenta = t2.i_num_cuenta
    LEFT JOIN
        emi_m_deuda_rotativa AS t3
        ON t1.mp_cuenta = t3.i_num_cuenta
        AND t2.i_id_fec_proceso = t3.i_id_fec_proceso
    WHERE
        t1.mp_pan = e_pan_tarjeta
        AND t2.i_id_fec_proceso = e_mes_consulta;
END ;;
DELIMITER ;

-- Estructura Obligatoria.
GRANT EXECUTE ON PROCEDURE db_tc_ods_emi.pa_mpg_cdetcartera TO 'admin'@'%';