/********************************************************************************/
/* Archivo:		  pa_mdp_ideuda_diferida.sp										*/
/* Motor de Base:		MYSQL													*/
/* Base de datos:		db_tc_ods												*/
/* Aplicacion:		  Migración Credimatic										*/
/* Servidor: 		  AWS														*/
/* Stored procedure:	pa_mdp_ideuda_diferida									*/
/* Procesamiento:		BATCH 													*/
/* Ult.ControlTarea:	GPR-6758                  								*/
/* Disenado por:		Iroute(F.Gomez)											*/
/* Fecha de escritura:	25/Ago/2025												*/
/* Ult.Referencia:		REF 1													*/
/********************************************************************************/
/*						IMPORTANTE												*/
/*	"Este programa es parte de los paquetes bancarios propiedad de				*/
/*	BANCO BOLIVARIANO S.A.														*/
/*	Su uso no autorizado queda expresamente prohibido asi como					*/
/*	cualquier alteracion o agregado hecho por alguno de sus						*/
/*	usuarios sin el debido consentimiento por escrito de la						*/
/*	Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante."				*/
/********************************************************************************/
/*						PROPOSITO												*/
/* Este stored procedure se encarga de procesar la deuda diferida,				*/
/* calculando saldos y consolidando información de varias tablas				*/
/* para alimentar la tabla final emi_m_deuda_diferida.							*/
/********************************************************************************/
/* MODIFICACIONES:																*/
/********************************************************************************/
/* REF	FECHA		AUTOR		RATIONAL										*/
/* 1	2025-08-25	Iroute(F.Gomez)	Emision Inicial								*/
/* 2	2025-08-26	Gemini		Correccion de violaciones y errores del reporte	*/
/********************************************************************************/

USE DB_TC_ODS_EMI;
DROP PROCEDURE IF EXISTS DB_TC_ODS_EMI.pa_mdp_ideuda_diferida;

DELIMITER $$
CREATE DEFINER=`admin`@`%` PROCEDURE `pa_mdp_ideuda_diferida`()
BEGIN
    -- Declaramos variables
    DECLARE v_fecha_proceso INT;
    DECLARE v_fecha_actual DATE;

    -- Obtener la fecha de proceso más reciente
    SELECT MAX(cu_processdate) INTO v_fecha_proceso
    FROM emi_t_cuenta_medio_pago;

    -- Obtener la fecha actual del sistema (Guayaquil, Ecuador)
    SET v_fecha_actual = CURRENT_DATE();

    -- Opcional: TRUNCATE TABLE emi_m_deuda_diferida;
    -- Descomentar si deseas una recarga completa cada vez

    -- Main INSERT statement to populate emi_m_deuda_diferida
    INSERT INTO emi_m_deuda_diferida (
        i_num_cuenta,
        i_cod_tip_dif,
        i_id_fec_trx,
        d_fec_trx,
        i_id_fec_proceso,
        i_empresa,
        i_id_tip_cred,
        i_id_est_cntbl,
        i_dias_vcdo,
        i_pagos_vcdo,
        i_plazo,
        i_cuota,
        m_saldo_cap,
        m_saldo_int,
        s_tarj_unica,
        m_cd_saldo
    )
    SELECT
        tcu.cu_cuenta AS i_num_cuenta,
        tcc.cc_codtipc AS i_cod_tip_dif,
        CAST(odftrx.i_cod_fec_visualizacion AS CHAR(8)) AS i_id_fec_trx,
        tcc.cc_fecaltcomp AS d_fec_trx,
        CAST(odfpro.i_cod_fec_visualizacion AS CHAR(8)) AS i_id_fec_proceso,
        tcu.cu_codent AS i_empresa,
        tcc.cc_tipolin AS i_id_tip_cred,
        tcu.cu_clasifcont AS i_id_est_cntbl,
        tic.ic_ndiasimpag AS i_dias_vcdo,
        tic.ic_numrecimp AS i_pagos_vcdo,
        tfi.fi_totcuotas AS i_plazo,
        tfi.fi_numultcuo AS i_cuota,
        tdc.cu_impcapital AS m_saldo_cap,
        tdc.cu_impintereses AS m_saldo_int,
        top.op_pan AS s_tarj_unica,
        (tfi.fi_imptotal - tfi.fi_impinttotal - tfi.fi_impamort) AS m_cd_saldo
    FROM
        emi_t_cuenta_medio_pago AS tcu
    LEFT JOIN
        emi_t_compra_cuota AS tcc ON tcu.cu_codent = tcc.cc_codent
                                 AND tcu.cu_centalta = tcc.cc_centalta
                                 AND tcu.cu_cuenta = tcc.cc_cuenta
                                 AND tcc.cc_tiporeg = 'CC'
    LEFT JOIN
        emi_t_operacion_od AS top ON tcc.cc_codent = top.op_codent
                                 AND tcc.cc_centalta = top.op_centalta
                                 AND tcc.cc_cuenta = top.op_cuenta
                                 AND tcc.cc_numopecuo = top.op_numopecuo
                                 AND top.op_tiporeg = 'OP'
    LEFT JOIN
        emi_t_contrato_impagado AS tic ON tcu.cu_codent = tic.ic_codent
                                     AND tcu.cu_centalta = tic.ic_centalta
                                     AND tcu.cu_cuenta = tic.ic_cuenta
                                     AND tic.ic_tiporeg = 'IC'
    LEFT JOIN
        emi_t_plan_financiacion AS tfi ON tcu.cu_codent = tfi.fi_codent
                                     AND tcu.cu_centalta = tfi.fi_centalta
                                     AND tcu.cu_cuenta = tfi.fi_cuenta
                                     AND tfi.fi_tiporeg = 'FI'
    LEFT JOIN
        emi_t_detalle_cuota AS tdc ON tcu.cu_codent = tdc.cu_codent
                                  AND tcu.cu_centalta = tdc.cu_centalta
                                  AND tcu.cu_cuenta = tdc.cu_cuenta
                                  AND tdc.cu_tiporeg = 'CU'
    LEFT JOIN
        ods_emi_fecha AS odftrx ON tcc.cc_fecaltcomp = odftrx.d_fecha
    LEFT JOIN
        ods_emi_fecha AS odfpro ON tcc.cc_processdate = odfpro.i_cod_fec_visualizacion
    WHERE
        tcu.cu_processdate = v_fecha_proceso;

END$$
DELIMITER ;

GRANT EXECUTE ON PROCEDURE DB_TC_ODS_EMI.pa_mdp_ideuda_diferida TO `admin`@`%`;