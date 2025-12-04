
/****************************************************************************/  
/*	Archivo:		    pa_mpg_icartera_diaria.sp                           */
/*	Motor de Base:		MYSQL					                            */
/*	Base de datos:		db_tc_ods				                            */
/*	Aplicacion:		    Migración Credimatic	                            */
/*	Servidor: 		    AWS                                                 */
/*	Stored procedure:	pa_mpg_icartera_diaria                              */
/*	Procesamiento:		BATCH 			                                    */
/*	Ult.ControlTarea:	GPR-6760                                            */
/*	Disenado por:		Iroute(F.Gomez)					                    */
/*	Fecha de escritura:	25/Ago/2025				                            */
/*	Ult.Referencia:		REF 1					                            */
/****************************************************************************/
/*						IMPORTANTE		                                    */
/*	"Este programa es parte de los paquetes bancarios propiedad de	        */
/*	BANCO BOLIVARIANO S.A.						                            */
/*	Su uso no autorizado queda expresamente prohibido asi como	            */
/*	cualquier alteracion o agregado hecho por alguno de sus		            */
/*	usuarios sin el debido consentimiento por escrito de la		            */
/*	Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante."	        */
/****************************************************************************/
/*                             PROPOSITO				                    */
/* Este SP extraerá e insertará datos en emi_m_cartera_diaria               */
/* basándose en las especificaciones proporcionadas, utilizando subconsultas*/
/* correlacionadas para obtener los últimos registros de las tablas de origen*/ 
/* y cálculos definidos.	                                                */
/*                                                                          */
/****************************************************************************/
/* MODIFICACIONES:							                                */
/* **************************************************************************/
/* REF  FECHA       AUTOR           RATIONAL                                */
/* 1  	2025-08-25  Iroute(F.Gomez) ????    				                */
/*      Emision Inicial                                                     */
/*--------------------------------------------------------------------------*/
/****************************************************************************/


USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS `pa_mpg_icartera_diaria`;
DROP PROCEDURE IF EXISTS DB_TC_ODS_EMI.`pa_mpg_icartera_diaria`;

DELIMITER ;;

USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS `pa_mpg_icartera_diaria`;
DROP PROCEDURE IF EXISTS DB_TC_ODS_EMI.`pa_mpg_icartera_diaria`;

DELIMITER ;;

CREATE DEFINER=`admin`@`%` PROCEDURE `pa_mpg_icartera_diaria`()
BEGIN
    -- Declaración de variables para el manejo de errores (en línea separada)
    DECLARE v_mensaje TEXT;

    -- Handler de errores obligatorio
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        GET DIAGNOSTICS CONDITION 1 v_mensaje = MESSAGE_TEXT;
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = v_mensaje;
    END;

    -- Se insertan los datos en la tabla final, emi_maestro_cartera_diaria.
    INSERT INTO emi_m_cartera_diaria (
        -- Mapeo de campos desde las tablas de origen
        i_num_cuenta,
        i_id_fec_proceso,
        i_id_fec_cor_act,
        i_empresa,
        m_sald_ant_rot,
        m_sald_act_rot,
        m_sald_act_dif,
        m_por_confirmar,
        m_pago_min,
        i_num_pagos_vcdos,
        m_deuda_vencida,
        m_pago_min_top,
        m_cuotas_dif,
        m_sald_disponible,
        m_pago_contado,
        m_sobregiro,
        m_sald_a_favor,
        m_int_rot_mes,
        m_int_mora_mes,
        m_int_dif_mes,
        m_cupo_utilizado,
        i_cod_oficina,
        i_id_calif_bb,
        m_capital_castigado,
        m_capital_ngi,
        m_capital_rotativo,
        m_capital_vcdo,
        m_capital_x_vcer,
        s_rep_r21_demand,
        s_indi_tip_deb_autor,
        d_fec_top_pag,
        i_fec_top_pag,
        s_afinidad,
        s_cta_autori_deb,
        m_a_pend_dif,
        s_mot_canc,
        m_monto_ult_pag,
        m_monto_ult_cons,
        i_id_fec_ult_cons,
        i_ejec_cta,
        d_fec_ult_pag,
        m_pag_mes,
        m_dev_mes,
        m_cred_mes
    )
    SELECT
        tcmp.cu_cuenta,
        ofe.i_id_fecha,
        ofe.i_id_fecha,
        tcmp.cu_codent,
        tlc.lc_saldiscre1,
        tlc.lc_saldiscre2,
        (tpf.fi_imptotal + tpf.fi_impinttotal + tpf.fi_impamort),
        ta.au_impautcon,
        tdlur.dr_impapl01,
        tci.ic_numrecimp,
        (tci.ic_impago + tci.ic_impapl ),
        tece.ex_impmin,
        tdc.cu_impcuota,
        (tlc.lc_saldiscre1 + tlc.lc_saldiscre2),
        tdlur.dr_impapl01,
        tlc.lc_saldiscrec1,
        tda.ca_saldacre,
        tdlur.dr_imprec03,
        tdlur.dr_imprec06,
        tdc.cu_impintereses,
        tlc.lc_sig_saldiscre1,
        tcmp.cu_centalta,
        tda.ca_codcat,
        tcc.cc_importe1,
        (tdlur.dr_imprec01 + tdlur.dr_impapl01 + tdlur.dr_impmin01),
        tlc.lc_saldiscre1,
        (tdci.il_impapl + tdci.il_importe + tdci.il_tipimp),
        tda.ca_impdemandado,
        tcmp.cu_inddomcarcre,
        tcmp.cu_fecproven,
        ofe.i_id_fecha,
        tcmp.cu_codconven,
        tlc.lc_ctacargo1,
        ta.au_impautcon,
        tda.ca_motbaja,
        tod.op_impfac,
        tod.op_impfac,
        tod.op_fecfac,
        NULL AS i_ejec_cta,
        tod.op_fecfac,
        COALESCE(v_pag_mes.suma_pago, 0), -- Reemplazo de subconsulta 1
        COALESCE(v_dev_mes.suma_devolucion, 0), -- Reemplazo de subconsulta 2
        COALESCE(v_cred_mes.suma_credito, 0) -- Reemplazo de subconsulta 3
    FROM
        emi_t_cuenta_medio_pago AS tcmp
    LEFT JOIN
        emi_t_dato_adic_contrato AS tda
        ON tcmp.cu_cuenta = tda.ca_cuenta
        AND tda.ca_processdate = CURDATE()
    LEFT JOIN
        emi_t_contrato_impagado AS tci
        ON tcmp.cu_cuenta = tci.ic_cuenta
    LEFT JOIN
        ods_emi_fecha AS ofe
        ON ofe.d_fecha = CURDATE()
    LEFT JOIN
        emi_t_limite_cuenta AS tlc
        ON tcmp.cu_cuenta = tlc.lc_cuenta
    LEFT JOIN
        emi_t_autorizacion AS ta
        ON tcmp.cu_cuenta = ta.au_cuenta
        AND ta.au_processdate = CURDATE()
    LEFT JOIN
        emi_t_plan_financiacion AS tpf
        ON tcmp.cu_cuenta = tpf.fi_cuenta
        AND tpf.fi_processdate = CURDATE()
    LEFT JOIN
        emi_t_desg_x_lin_ult_reci AS tdlur
        ON tcmp.cu_cuenta = tdlur.dr_cuenta
        AND tdlur.dr_processdate = CURDATE()
    LEFT JOIN
        emi_t_ext_cred_ex AS tece
        ON tcmp.cu_cuenta = tece.ex_cuenta
        AND tece.ex_processdate = CURDATE()
    LEFT JOIN
        emi_t_detalle_cuota AS tdc
        ON tcmp.cu_cuenta = tdc.cu_cuenta
        AND tdc.cu_processdate = CURDATE()
    LEFT JOIN
        emi_t_cartera_congelada AS tcc
        ON tcmp.cu_cuenta = tcc.cc_cuenta
        AND tcc.cc_processdate = CURDATE()
    LEFT JOIN
        emi_t_desg_contr_impaga AS tdci
        ON tcmp.cu_cuenta = tdci.il_cuenta
        AND tdci.il_processdate = CURDATE()
    LEFT JOIN
        emi_t_operacion_od AS tod
        ON tcmp.cu_cuenta = tod.op_cuenta
        AND tod.op_processdate = CURDATE()

    -- REEMPLAZO DE SUBCONSULTAS: Pagos del mes (op_tipofac IN (3, 7))
    LEFT JOIN (
        SELECT
            op_cuenta,
            SUM(op_impfac) AS suma_pago
        FROM
            emi_t_operacion_od
        WHERE
            op_processdate = CURDATE()
            AND op_tipofac IN (3, 7)
        GROUP BY
            op_cuenta
    ) AS v_pag_mes
        ON tcmp.cu_cuenta = v_pag_mes.op_cuenta

    -- REEMPLAZO DE SUBCONSULTAS: Devoluciones del mes (op_tipofac = 2)
    LEFT JOIN (
        SELECT
            op_cuenta,
            SUM(op_impfac) AS suma_devolucion
        FROM
            emi_t_operacion_od
        WHERE
            op_processdate = CURDATE()
            AND op_tipofac = 2
        GROUP BY
            op_cuenta
    ) AS v_dev_mes
        ON tcmp.cu_cuenta = v_dev_mes.op_cuenta

    -- REEMPLAZO DE SUBCONSULTAS: Créditos del mes (op_tipofac = 8)
    LEFT JOIN (
        SELECT
            op_cuenta,
            SUM(op_impfac) AS suma_credito
        FROM
            emi_t_operacion_od
        WHERE
            op_processdate = CURDATE()
            AND op_tipofac = 8
        GROUP BY
            op_cuenta
    ) AS v_cred_mes
        ON tcmp.cu_cuenta = v_cred_mes.op_cuenta

    WHERE
        tcmp.cu_fecbaja IS NULL
        AND tcmp.cu_codestcta = 1;
END ;;

DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.`pa_mpg_icartera_diaria` TO 'admin'@'%'; ;;

DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.`pa_mpg_icartera_diaria` TO 'admin'@'%';