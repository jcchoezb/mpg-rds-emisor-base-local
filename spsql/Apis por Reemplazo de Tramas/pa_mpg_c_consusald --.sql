
/****************************************************************************/
/*	Archivo:			pa_mpg_c_consusald.sp                               */
/*	Motor de Base:		MYSQL                                               */
/*	Base de datos:		db_tc_ods_emi                                       */
/*	Aplicacion:			Migración CREDIMATIC                                */
/*	Servidor: 			AWS                                                 */
/*	Stored procedure:	pa_mpg_c_consusald                                  */
/*	Procesamiento:		BATCH                                               */
/*	Ult.ControlTarea:	GPR-6520                                            */
/*	Disenado por:		Iroute (Stalin Consuegra)                           */
/*	Fecha de escritura:	25/Ago/2025                                         */
/*	Ult.Referencia:		REF 1                                               */
/****************************************************************************/
/*						IMPORTANTE                                          */
/*	"Este programa es parte de los paquetes bancarios propiedad de          */
/*	BANCO BOLIVARIANO S.A.                                                  */
/*	Su uso no autorizado queda expresamente prohibido asi como              */
/*	cualquier alteracion o agregado hecho por alguno de sus                 */
/*	usuarios sin el debido consentimiento por escrito de la                 */
/*	Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante."         */
/****************************************************************************/
/*	PROPOSITO:	Consulta información de saldos y deuda de una cuenta a      */
/*  partir del Número de Tarjeta (PAN).                                     */
/****************************************************************************/
/* MODIFICACIONES:                                                          */
/****************************************************************************/
/* REF  FECHA        AUTOR         	RATIONAL                                */
/* 1    25/Ago/2025  Iroute (Stalin Consuegra)        GPR-6520              */
/* Creación inicial del SP                                                  */
/****************************************************************************/

USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS `pa_mpg_c_consusald`;
DROP PROCEDURE IF EXISTS DB_TC_ODS_EMI.`pa_mpg_c_consusald`;

DELIMITER ;;

CREATE DEFINER=`admin`@`%` PROCEDURE `pa_mpg_c_consusald`(
	IN e_pan VARCHAR(22),
    OUT s_cuenta VARCHAR(12),
    OUT s_nomb VARCHAR(35),
    OUT s_sald_dif DECIMAL(17,2),
    OUT s_sald_rot DECIMAL(17,2),
    OUT s_pago_min_top DECIMAL(17,2),
    OUT s_fec_top_pag DATE,
    OUT s_pago_conta DECIMAL(17,2),
	OUT s_deud_venc DECIMAL(17,2),
    OUT s_ant_sald_rot DECIMAL(17,2),
    OUT s_ant_sald_dif DECIMAL(17,2),
    OUT s_fec_corte DATE
)
BEGIN
    DECLARE v_existe INT DEFAULT 0;
    DECLARE v_mensaje TEXT;
    
    -- Manejo de errores obligatorio
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
    END;

    -- Validación de existencia usando SELECT 1 (Estándar)
    SELECT 1
    INTO v_existe
    FROM emi_t_medio_pago_tarjeta AS mt
    WHERE mt.mp_pan = e_pan
    LIMIT 1;

    IF v_existe = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'No existe tarjeta (PAN) registrada.';
    END IF;

    -- SELECT con alias explícitos y JOINs estructurados (Estándar)
	SELECT
		mt.mp_cuenta,
        dt.ta_nombenred,
        ca.m_sald_act_dif,
        ca.m_sald_act_rot,
        ca.m_pago_min_top,
        ca.d_fec_top_pag,
        ca.m_pago_contado,
        ca.m_deuda_vencida,
        li.lc_saldiscre1,
        li.lc_saldiscrec1,
        co.ca_fecultfac
	INTO
		s_cuenta, 
        s_nomb, 
        s_sald_dif, 
        s_sald_rot,
        s_pago_min_top, 
        s_fec_top_pag, 
        s_pago_conta,
        s_deud_venc, 
        s_ant_sald_rot, 
        s_ant_sald_dif, 
        s_fec_corte
	FROM emi_t_medio_pago_tarjeta AS mt
	LEFT JOIN emi_m_cartera_diaria AS ca
        ON ca.i_num_cuenta = mt.mp_cuenta
	LEFT JOIN emi_t_limite_cuenta AS li
        ON li.lc_cuenta = mt.mp_cuenta
	LEFT JOIN emi_t_dato_adic_contrato AS co
        ON co.ca_cuenta = mt.mp_cuenta
	LEFT JOIN emi_t_dato_adic_tarjeta AS dt
        ON dt.ta_cuenta = mt.mp_cuenta
	WHERE mt.mp_pan = e_pan
	LIMIT 1;

    -- Validación adicional si los datos principales de saldo no se encuentran (aunque la tarjeta sí exista)
    IF s_sald_dif IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Tarjeta encontrada, pero no se recuperaron los datos de saldos asociados a la cuenta.';
    END IF;
END ;;

DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.`pa_mpg_c_consusald` TO 'admin'@'%';