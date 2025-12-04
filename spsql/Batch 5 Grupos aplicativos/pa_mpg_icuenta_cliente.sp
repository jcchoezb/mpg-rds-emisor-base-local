

/****************************************************************************/
/*	Archivo:		pa_mpg_icuenta_cliente.sp                               */
/*	Motor de Base:		MYSQL                                               */
/*	Base de datos:		db_tc_ods                                           */
/*	Aplicacion:		Migración Credimatic                                    */
/*	Servidor: 		AWS                                                     */
/*	Stored procedure:	pa_mpg_icuenta_cliente                              */
/*	Procesamiento:		BATCH                                               */
/*	Ult.ControlTarea:	GPR-6759                                            */
/*	Disenado por:		Iroute(F.Gomez)                                     */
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
/*	                             PROPOSITO                                  */
/*	Este SP extraerá e insertará datos en emi_m_cuenta_cliente, eliminando*/
/*	subconsultas y utilizando JOINs para un mejor rendimiento y legibilidad.*/
/****************************************************************************/
/* MODIFICACIONES:                                                          */
/* **************************************************************************/
/* REF  FECHA      AUTOR       RATIONAL                                     */
/* 1 	2025-08-25 Iroute(F.Gomez)                                          */
/* Emision Inicial                                                          */
/*--------------------------------------------------------------------------*/
/* 2    2025-08-25 Gemini       Reestructuracion completa para cumplir con las  */
/* reglas de codificacion (formato y eliminacion   							*/
/* de subconsultas).                                						*/
/*--------------------------------------------------------------------------*/


USE DB_TC_ODS_EMI;

DROP PROCEDURE IF EXISTS `pa_mpg_icuenta_cliente`;
DROP PROCEDURE IF EXISTS DB_TC_ODS_EMI.`pa_mpg_icuenta_cliente`;

DELIMITER ;;


CREATE DEFINER=`admin`@`%` PROCEDURE `pa_mpg_icuenta_cliente`()
BEGIN
    TRUNCATE TABLE emi_m_cuenta_cliente;

    INSERT INTO emi_m_cuenta_cliente (
        i_num_cuenta,
        i_cod_cliente,
        i_id_direc_envio,
        i_id_estado,
        i_id_fec_apertura,
        i_id_fec_cancelacion,
        i_id_fec_activacion,
        i_id_fec_ult_pago,
        i_id_fec_ult_con,
        i_id_fec_ult_rees,
        i_id_fec_ult_ref,
        i_id_fec_castigo,
        i_id_fec_cierre,
        i_id_fec_proceso,
        i_id_calif_bb,
        i_id_ofi_aper,
        i_id_ofi_aten,
        s_num_bin,
        s_cod_ciclo,
        i_id_des_producto,
        i_id_afinidad,
        s_corporativo,
        m_monto_autorizado,
        m_monto_disponible,
        m_mon_ult_pago,
        m_monto_ult_cons,
        m_mon_dem,
        m_ult_rees,
        m_mon_ult_ref,
        i_empresa,
        i_fec_inactivacion,
        i_fec_ult_cam_est,
        i_num_bin,
        i_fec_corte_hist,
        s_campana,
        i_fec_min_cons,
        m_cred_dentro_fec_top_pag,
        s_indi_cta_vinc,
        s_indi_socio_fund,
        i_cod_garante,
        s_cuenta_debito,
        s_tip_direccion,
        s_cod_oper_cred,
        s_seg_cred,
        s_tipocredito
    )
    SELECT
        tcu.cu_cuenta,
        tcu.cu_identcli,
        tdpc.dc_numvia,
        CONVERT(tcu.cu_codestcta, SIGNED),
        odf_apertura.i_id_fecha,
        odf_cancelacion.i_id_fecha,
        odf_activacion.i_id_fecha,
        odf_ult_pago.i_id_fecha,
        odf_ult_con.i_id_fecha,
        odf_ult_rees.i_id_fecha,
        odf_ult_ref.i_id_fecha,
        odf_castigo.i_id_fecha,
        odf_cierre.i_id_fecha,
        /* i_id_fec_proceso desde ods_emi_fecha (id de fecha) */
        odf_proceso.i_id_fecha,
        tdac.ca_codcat,
        tcu.cu_centalta,
        tcu.cu_ofigestora,
        SUBSTRING(tmt.mp_pan,1,6),
        tdac.ca_grupoliq,
        tcu.cu_subprodu,
        tcu.cu_codconven,
        tcu.cu_indctaemp,
        (tlc.lc_salautcre1 + COALESCE(tlc.lc_saldispocrec1, 0)),
        (tlc.lc_saldispocre1 + COALESCE(tlc.lc_saldispocrec1, 0)),
        op_pago.op_impamort,
        op_con.op_impfac,
        tdac.ca_impdemandado,
        MAX(CASE WHEN op.op_tipofac = 4 THEN 1 ELSE 0 END),
        MAX(CASE WHEN op.op_tipofac = 5 THEN 1 ELSE 0 END),
        tcu.cu_codent,
        tcu.cu_fecbaja,
        /* i_fec_ult_cam_est desde tcu.cu_fecultestcta */
        COALESCE(
            STR_TO_DATE(
                CASE
                    WHEN LENGTH(TRIM(CAST(tcu.cu_fecultestcta AS CHAR))) = 10 THEN CAST(tcu.cu_fecultestcta AS CHAR)
                    WHEN LENGTH(TRIM(CAST(tcu.cu_fecultestcta AS CHAR))) = 8  THEN CAST(tcu.cu_fecultestcta AS CHAR)
                    ELSE NULL
                END,
                CASE
                    WHEN LENGTH(TRIM(CAST(tcu.cu_fecultestcta AS CHAR))) = 10 THEN '%Y-%m-%d'
                    WHEN LENGTH(TRIM(CAST(tcu.cu_fecultestcta AS CHAR))) = 8  THEN '%Y%m%d'
                    ELSE NULL
                END
            ),
            DATE(tcu.cu_fecultestcta)
        ),
        SUBSTRING(tmt.mp_pan,1,6),
        STR_TO_DATE(
            CASE
                WHEN LENGTH(TRIM(tdac.ca_fecultfac)) = 10 THEN tdac.ca_fecultfac
                WHEN LENGTH(TRIM(tdac.ca_fecultfac)) = 8 THEN tdac.ca_fecultfac
                ELSE NULL
            END,
            CASE
                WHEN LENGTH(TRIM(tdac.ca_fecultfac)) = 10 THEN '%Y-%m-%d'
                WHEN LENGTH(TRIM(tdac.ca_fecultfac)) = 8 THEN '%Y%m%d'
                ELSE NULL
            END
        ),
        tcc.cm_codcam,
        null as i_fec_min_cons,
        op_con.op_impfac,
        SUBSTRING(tcu.cu_subprodu, 1, 1),
        NULL,
        tcu.cu_identcli,
        CASE WHEN tcu.cu_inddomcarcre = 'S' THEN tlc.lc_ctacargo1 ELSE NULL END,
        tdpc.dc_tipdirecc,
        SUBSTRING(tcu.cu_subprodu, 2, 1),
        SUBSTRING(tcu.cu_subprodu, 2, 1),
        SUBSTRING(tcu.cu_subprodu, 2, 1)
    FROM
        emi_t_cuenta_medio_pago AS tcu
    LEFT JOIN
        emi_t_direc_per_x_contr AS tdpc
            ON TRIM(tcu.cu_codent) = TRIM(tdpc.dc_codent)
           AND TRIM(tcu.cu_centalta) = TRIM(tdpc.dc_centalta)
           AND TRIM(tcu.cu_cuenta) = TRIM(tdpc.dc_cuenta)
           AND tdpc.dc_tiporeg = 'DC'
    LEFT JOIN
        emi_t_dato_adic_contrato AS tdac
            ON TRIM(tcu.cu_codent) = TRIM(tdac.ca_codent)
           AND TRIM(tcu.cu_centalta) = TRIM(tdac.ca_centalta)
           AND TRIM(tcu.cu_cuenta) = TRIM(tdac.ca_cuenta)
           AND tdac.ca_tiporeg = 'CA'
    LEFT JOIN
        emi_t_limite_cuenta AS tlc
            ON TRIM(tcu.cu_codent) = TRIM(tlc.lc_codent)
           AND TRIM(tcu.cu_centalta) = TRIM(tlc.lc_centalta)
           AND TRIM(tcu.cu_cuenta) = TRIM(tlc.lc_cuenta)
           AND tlc.lc_tiporeg = 'LC'
    LEFT JOIN
        emi_t_medio_pago_tarjeta AS tmt
            ON TRIM(tcu.cu_codent) = TRIM(tmt.mp_codent)
           AND TRIM(tcu.cu_centalta) = TRIM(tmt.mp_centalta)
           AND TRIM(tcu.cu_cuenta) = TRIM(tmt.mp_cuenta)
           AND tmt.mp_tiporeg = 'MP'
    LEFT JOIN
        emi_t_campania_contrato AS tcc
            ON TRIM(tcu.cu_codent) = TRIM(tcc.cm_codent)
           AND TRIM(tcu.cu_centalta) = TRIM(tcc.cm_centalta)
           AND TRIM(tcu.cu_cuenta) = TRIM(tcc.cm_cuenta)
           AND tcc.cm_tiporeg = 'CM'
    LEFT JOIN
        emi_t_operacion_od AS op
            ON TRIM(tcu.cu_codent) = TRIM(op.op_codent)
           AND TRIM(tcu.cu_centalta) = TRIM(op.op_centalta)
           AND TRIM(tcu.cu_cuenta) = TRIM(op.op_cuenta)
           AND op.op_tiporeg = 'OP'
    LEFT JOIN
        emi_t_operacion_od AS op_pago
            ON TRIM(tcu.cu_codent) = TRIM(op_pago.op_codent)
           AND TRIM(tcu.cu_centalta) = TRIM(op_pago.op_centalta)
           AND TRIM(tcu.cu_cuenta) = TRIM(op_pago.op_cuenta)
           AND op_pago.op_tiporeg = 'OP'
           AND op_pago.op_tipofac IN (20,21)
    LEFT JOIN
        emi_t_operacion_od AS op_con
            ON TRIM(tcu.cu_codent) = TRIM(op_con.op_codent)
           AND TRIM(tcu.cu_centalta) = TRIM(op_con.op_centalta)
           AND TRIM(tcu.cu_cuenta) = TRIM(op_con.op_cuenta)
           AND op_con.op_tiporeg = 'OP'
           AND op_con.op_impfac > 0
    LEFT JOIN
        ods_emi_fecha AS odf_apertura
            ON DATE(tcu.cu_fecalta) = DATE(odf_apertura.d_fecha)
    LEFT JOIN
        ods_emi_fecha AS odf_cancelacion
            ON DATE(tcu.cu_fecbaja) = DATE(odf_cancelacion.d_fecha)
    LEFT JOIN
        ods_emi_fecha AS odf_activacion
            ON DATE(tcu.cu_fecalta) = DATE(odf_activacion.d_fecha)
    LEFT JOIN
        ods_emi_fecha AS odf_ult_pago
            ON STR_TO_DATE(
                CASE
                    WHEN LENGTH(TRIM(tdac.ca_fecultfac)) = 10 THEN tdac.ca_fecultfac
                    WHEN LENGTH(TRIM(tdac.ca_fecultfac)) = 8  THEN tdac.ca_fecultfac
                    ELSE NULL
                END,
                CASE
                    WHEN LENGTH(TRIM(tdac.ca_fecultfac)) = 10 THEN '%Y-%m-%d'
                    WHEN LENGTH(TRIM(tdac.ca_fecultfac)) = 8  THEN '%Y%m%d'
                    ELSE NULL
                END
            ) = DATE(odf_ult_pago.d_fecha)
    LEFT JOIN
        ods_emi_fecha AS odf_ult_con
            ON STR_TO_DATE(
                CASE
                    WHEN LENGTH(TRIM(tdac.ca_fecultfac)) = 10 THEN tdac.ca_fecultfac
                    WHEN LENGTH(TRIM(tdac.ca_fecultfac)) = 8  THEN tdac.ca_fecultfac
                    ELSE NULL
                END,
                CASE
                    WHEN LENGTH(TRIM(tdac.ca_fecultfac)) = 10 THEN '%Y-%m-%d'
                    WHEN LENGTH(TRIM(tdac.ca_fecultfac)) = 8  THEN '%Y%m%d'
                    ELSE NULL
                END
            ) = DATE(odf_ult_con.d_fecha)
    LEFT JOIN
        ods_emi_fecha AS odf_ult_rees
            ON STR_TO_DATE(
                CASE
                    WHEN LENGTH(TRIM(tdac.ca_fecrefi)) = 10 THEN tdac.ca_fecrefi
                    WHEN LENGTH(TRIM(tdac.ca_fecrefi)) = 8  THEN tdac.ca_fecrefi
                    ELSE NULL
                END,
                CASE
                    WHEN LENGTH(TRIM(tdac.ca_fecrefi)) = 10 THEN '%Y-%m-%d'
                    WHEN LENGTH(TRIM(tdac.ca_fecrefi)) = 8  THEN '%Y%m%d'
                    ELSE NULL
                END
            ) = DATE(odf_ult_rees.d_fecha)
    LEFT JOIN
        ods_emi_fecha AS odf_ult_ref
            ON STR_TO_DATE(
                CASE
                    WHEN LENGTH(TRIM(tdac.ca_fecrefi)) = 10 THEN tdac.ca_fecrefi
                    WHEN LENGTH(TRIM(tdac.ca_fecrefi)) = 8  THEN tdac.ca_fecrefi
                    ELSE NULL
                END,
                CASE
                    WHEN LENGTH(TRIM(tdac.ca_fecrefi)) = 10 THEN '%Y-%m-%d'
                    WHEN LENGTH(TRIM(tdac.ca_fecrefi)) = 8  THEN '%Y%m%d'
                    ELSE NULL
                END
            ) = DATE(odf_ult_ref.d_fecha)
    LEFT JOIN
        ods_emi_fecha AS odf_castigo
            ON STR_TO_DATE(
                CASE
                    WHEN LENGTH(TRIM(tcu.cu_fecultestcta)) = 10 THEN tcu.cu_fecultestcta
                    WHEN LENGTH(TRIM(tcu.cu_fecultestcta)) = 8  THEN tcu.cu_fecultestcta
                    ELSE NULL
                END,
                CASE
                    WHEN LENGTH(TRIM(tcu.cu_fecultestcta)) = 10 THEN '%Y-%m-%d'
                    WHEN LENGTH(TRIM(tcu.cu_fecultestcta)) = 8  THEN '%Y%m%d'
                    ELSE NULL
                END
            ) = DATE(odf_castigo.d_fecha)
    LEFT JOIN
        ods_emi_fecha AS odf_cierre
            ON DATE(tcu.cu_fecbaja) = DATE(odf_cierre.d_fecha)
    /* NUEVO: resolución de cu_processdate para obtener i_id_fec_proceso */
    LEFT JOIN
        ods_emi_fecha AS odf_proceso
            ON DATE(
                COALESCE(
                    STR_TO_DATE(
                        CASE
                            WHEN LENGTH(TRIM(CAST(tcu.cu_processdate AS CHAR))) = 8  THEN CAST(tcu.cu_processdate AS CHAR)
                            WHEN LENGTH(TRIM(CAST(tcu.cu_processdate AS CHAR))) = 10 THEN CAST(tcu.cu_processdate AS CHAR)
                            ELSE NULL
                        END,
                        CASE
                            WHEN LENGTH(TRIM(CAST(tcu.cu_processdate AS CHAR))) = 8  THEN '%Y%m%d'
                            WHEN LENGTH(TRIM(CAST(tcu.cu_processdate AS CHAR))) = 10 THEN '%Y-%m-%d'
                            ELSE NULL
                        END
                    ),
                    DATE(tcu.cu_processdate)  -- si ya viene como DATE/DATETIME
                )
            ) = DATE(odf_proceso.d_fecha)
    WHERE TRIM(tcu.cu_cuenta) != ''
    GROUP BY
        tcu.cu_codent,
        tcu.cu_centalta,
        tcu.cu_cuenta;
END ;;

DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.`pa_mpg_icuenta_cliente` TO 'admin'@'%';