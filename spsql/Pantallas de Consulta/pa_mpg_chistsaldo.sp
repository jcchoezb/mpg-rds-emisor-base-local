/****************************************************************************/
/*	Archivo:			pa_mpg_chistsaldo.sp                                */
/*	Motor de Base:		MYSQL                                                */
/*	Base de datos:		db_tc_ods_emi                                        */
/*	Aplicacion:			Migración CREDIMATIC                                         */
/*	Servidor: 			AWS                                          */
/*	Stored procedure:	pa_mpg_chistsaldo                              */
/*	Procesamiento:		BATCH                                         */
/*	Ult.ControlTarea:	GPR-6544                                       */
/*	Disenado por:		Iroute (Luber Torres)                                              */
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
/*	PROPOSITO:	Obtiene el detalle del histórico de saldos y movimientos      */
/* para una cuenta específica, ya sea para una fecha de balance concreta        */
/* o para los últimos 6 meses si no se especifica la fecha.                          */
/****************************************************************************/
/*	MODIFICACIONES:                                                          */
/****************************************************************************/
/*	REF  FECHA        AUTOR         	RATIONAL                             */
/*	1    25/Ago/2025 Iroute (Luber Torres)       GPR-6544                        */
/*	     Creación inicial del SP                                                                            */
/****************************************************************************/

USE db_tc_ods_emi;

-- Estructura Obligatoria.
DROP PROCEDURE IF EXISTS pa_mpg_chistsaldo;
DROP PROCEDURE IF EXISTS db_tc_ods_emi.pa_mpg_chistsaldo;

DELIMITER ;;
CREATE DEFINER=`admin`@`%` PROCEDURE pa_mpg_chistsaldo( -- Nomenclatura: pa_mpg_chistsaldo (Consulta específica, Histórico Saldo)
    -- Parámetros de entrada (Prefijo e_)
    IN e_num_cuenta VARCHAR(20),
    IN e_fec_balance VARCHAR(20)
)
BEGIN
    -- Declaración de variables
    DECLARE v_mensaje TEXT; -- Se cambia a TEXT para cumplir con el estándar.

    -- Manejo de errores obligatorio (Estándar 4)
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje; -- Se corrige para usar SIGNAL, cumpliendo el estándar.
    END;

    -- Lógica del SP

    -- Lógica para consultar histórico (últimos 6 meses)
    IF e_fec_balance IS NULL OR e_fec_balance = '' THEN
        SELECT
            cd.m_sald_ant_rot AS saldoAnterior,
            (cd.m_int_rot_mes + cd.m_int_mora_mes + cd.m_int_dif_mes) AS interesAnterior,
            cd.m_compras_mes AS compras,
            cd.m_avances_mes AS avances,
            cd.m_debitos_mes AS notasDebito,
            cd.m_int_rot_mes AS interesRotativo,
            cd.m_int_dif_mes AS interesDiferido,
            cd.m_pag_mes AS pagos,
            cd.m_dev_mes AS devoluciones,
            cd.m_cred_mes AS notasCredito,
            cd.m_sald_act_rot AS saldoActual,
            cd.m_sald_act_dif AS diferidos,
            (cd.m_sald_act_rot + cd.m_sald_act_dif) AS total,
            cd.m_pago_min_top AS pagoMinimo,
            cd.m_deuda_vencida AS pagosVencidos,
            cd.m_sobregiro AS sobregiro,
            (dr.m_cost_ope_xvcr + dr.m_cos_oper_dxvcr) AS gastosOperativos,
            dr.m_cos_comi_xvcr AS comisionRotativa,
            cd.i_id_fec_proceso AS fechaBalance
        FROM
            emi_m_cartera_diaria cd
        LEFT JOIN
            emi_m_deuda_rotativa dr
            ON dr.i_num_cuenta = cd.i_num_cuenta
            AND dr.i_id_fec_proceso = cd.i_id_fec_proceso
        WHERE
            cd.i_num_cuenta = e_num_cuenta
            AND cd.i_id_fec_proceso BETWEEN DATE_FORMAT(DATE_SUB(CURDATE(), INTERVAL 6 MONTH), '%Y%m')
                                    AND DATE_FORMAT(CURDATE(), '%Y%m')
        ORDER BY
            cd.i_id_fec_proceso DESC;

    -- Lógica para consultar una fecha específica
    ELSE
        SELECT
            cd.m_sald_ant_rot AS saldoAnterior,
            (cd.m_int_rot_mes + cd.m_int_mora_mes + cd.m_int_dif_mes) AS interesAnterior,
            cd.m_compras_mes AS compras,
            cd.m_avances_mes AS avances,
            cd.m_debitos_mes AS notasDebito,
            cd.m_int_rot_mes AS interesRotativo,
            cd.m_int_dif_mes AS interesDiferido,
            cd.m_pag_mes AS pagos,
            cd.m_dev_mes AS devoluciones,
            cd.m_cred_mes AS notasCredito,
            cd.m_sald_act_rot AS saldoActual,
            cd.m_sald_act_dif AS diferidos,
            (cd.m_sald_act_rot + cd.m_sald_act_dif) AS total,
            cd.m_pago_min_top AS pagoMinimo,
            cd.m_deuda_vencida AS pagosVencidos,
            cd.m_sobregiro AS sobregiro,
            (dr.m_cost_ope_xvcr + dr.m_cos_oper_dxvcr) AS gastosOperativos,
            dr.m_cos_comi_xvcr AS comisionRotativa,
            cd.i_id_fec_proceso AS fechaBalance
        FROM
            emi_m_cartera_diaria cd
        LEFT JOIN
            emi_m_deuda_rotativa dr
            ON dr.i_num_cuenta = cd.i_num_cuenta
            AND dr.i_id_fec_proceso = e_fec_balance
        WHERE
            cd.i_num_cuenta = e_num_cuenta
            AND cd.i_id_fec_proceso = e_fec_balance;
    END IF;
END ;;
DELIMITER ;

-- Estructura Obligatoria.
GRANT EXECUTE ON PROCEDURE db_tc_ods_emi.pa_mpg_chistsaldo TO 'admin'@'%';