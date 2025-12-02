/********************************************************************************/
/* Archivo:            pa_tc_crpt_aux_tarjeta.sp                                */
/* Motor de Base:      SYBASE                                                   */
/* Base de datos:      db_tarjeta_bb                                            */
/* Servidor:           HP-ACT                                                   */
/* Aplicacion:         ATM                                                      */
/* Stored procedure:   pa_tc_crpt_aux_tarjeta                                   */
/* Procesamiento:      BATCH                                                    */
/* Ult.ControlTarea:   R-MDP-CC-SGC00046395                                     */
/* Ult.Referencia:     REF 1                                                    */
/* Disenado por:       Carlos Veintemilla                                       */
/* Fecha de escritura: 01/Jun/2023                                              */
/********************************************************************************/
/*                          IMPORTANTE                                          */
/*  Este programa es parte de los paquetes bancarios propiedad de               */
/*  "BANCO BOLIVARIANO C.A."                                                    */
/*  Su uso no autorizado queda expresamente prohibido asi como                  */
/*  cualquier alteracion o agregado hecho por alguno de sus                     */
/*  usuario sin el debido consentimiento por escrito de la                      */
/*  Presidencia Ejecutiva de BANCO BOLIVARIANO o su representante               */
/********************************************************************************/
/* PROPOSITO:                                                                   */
/* Devuelva la cantidad de tarjetas renovadas ese dia.                          */
/********************************************************************************/
/*  MODIFICACIONES                                                              */
/********************************************************************************/
/*  REF   FECHA             AUTOR                           TAREA               */
/*    1   01/Jun/2023       Carlos Veintemilla Arias        MDP-CC-SGC00046395  */
/*        Emision inicial                                                       */
/*        Actualizacion     Luis Zapatier Cortez                                */
/********************************************************************************/
use db_tarjeta_bb
go

if exists(select 1 from sysobjects where name = 'pa_tc_crpt_aux_tarjeta' and type = 'P')
begin	
	drop procedure dbo.pa_tc_crpt_aux_tarjeta
	if exists(select 1 from sysobjects where name = 'pa_tc_crpt_aux_tarjeta' and type = 'P')
		PRINT '<<< DROP PROCEDURE pa_tc_crpt_aux_tarjeta -- ERROR -- >>>'
	else
		PRINT '== DROP PROCEDURE pa_tc_crpt_aux_tarjeta *OK* =='
end
go

create procedure dbo.pa_tc_crpt_aux_tarjeta
(
	@e_fecha_proceso	date
)
as
begin

	--Temporal para datos de la tarjetam el segmento y el cliente 
	if object_id('tempdb.dbo.#tmp_tarjeta_segmento') is not null
	begin
		drop table #tmp_tarjeta_segmento
	end
	
	--Seleccionar los datos de la tarjetam el segmento y el cliente
	select
		ma.ma_co_clie as identificacion,
		rtrim(ltrim(str_replace(str_replace(str_replace(str_replace(p_p_apellido + ' ' +  p_s_apellido + ' ' + en_nombre,char(13),' '),char(9),' '),char(10),' '),'"',''))) as nombre,
		convert(varchar(20),ma.ma_c_nta) as cuenta,
		(select codigo + ' - ' + descripcion
			from db_general..tcr_tmp_catalogo
			where catalogo = 'Tipotarjeta_tdc'
			and codigo = ma.ma_ti_tarj
		) as tipo_tarjeta,
		(select codigo + ' - ' + descripcion
			from db_general..tcr_tmp_catalogo
			where catalogo = 'Afinidades'
			and codigo = ma.ma_ti_afin 
		) as afinidad, 
		ma.ma_fe_aper as fecha_apertura,
		ma.ma_fe_vali_plas as fecha_vencimiento,
		(select codigo + ' - ' + descripcion
			from db_general..tcr_tmp_catalogo
			where catalogo = 'ESTADOS'
			and codigo = ma.ma_ti_esta_cta 
		) as estado_cuenta, 
		(select codigo + ' - ' + descripcion
			from db_general..tcr_tmp_catalogo
			where catalogo = 'ESTADOS'
			and codigo = ma.ma_ti_esta_tar 
		) as estado_tarjeta, 
		ma.ma_mo_limi_rota as cupo,
		(select codigo + ' - ' + descripcion
			from db_general..tcr_tmp_catalogo
			where catalogo = 'CODIGOOPERACION'
			and codigo = ma.ac_s_cod_oper_cred 
		) as segmento,
		(select rtrim(ltrim(ca.codigo)) + ' - ' + rtrim(ltrim(ca.valor))
			from cobis..cl_tabla ta
			join cobis..cl_catalogo ca
				on ta.codigo = ca.tabla
			where ta.tabla = 'cl_situacion_laboral'
			and ca.codigo = en.p_situacion_laboral
		) as situacion_laboral,
		case
			when en.en_subtipo = 'C' then  isnull((select ap_re_vtas_netas 
													from cobis..cl_activos_pasivos c
													where c.ap_ente = en.en_ente),0.00) 
			else isnull((select sum (b.di_valor) 
						from cobis..cl_det_ingresos b
						where b.di_ente = en.en_ente
						and b.di_tipo_det = 1),0.00)
		end as ventas_mensual,
		case
			when en.en_subtipo = 'C' then  isnull((select ap_re_vtas_netas 
													from cobis..cl_activos_pasivos c
													where c.ap_ente = en.en_ente),0.00) *12
			else isnull((select sum (b.di_valor)
							from cobis..cl_det_ingresos b
							where b.di_ente = en.en_ente
							and b.di_tipo_det = 1),0.00) *12
		end as ventas_anual,
		en.en_ente as ente
	into #tmp_tarjeta_segmento
	from db_tarjeta_bb..tc_maestro_bb ma
	join cobis..cl_ente en
		on ma.ma_co_clie = en.en_ced_ruc
	where ma_tipocredito = (select pa_char
		from cobis..cl_parametro
		where pa_nemonico = 'CREMIC')
	
	create index i_tmp_tarjeta_segmento_01 on #tmp_tarjeta_segmento (ente,cuenta)
	update index statistics #tmp_tarjeta_segmento 
	
	--Temporal para datos del r20
	if object_id('tempdb.dbo.#tmp_r20visa') is not null
	begin
		drop table #tmp_r20visa
	end

	--Seleccionar ultimo datos en el r20 de las tarjetas
	select r20_numero_tarjeta, --cuenta
		r20_tipo_tarjeta, 
		r20_ente,
		r20_fecha_corte,
		r20_cant_adicionales as numero_adicionales
	into  #tmp_r20visa
	from cob_super..cs_r20visa r20
	inner join #tmp_tarjeta_segmento ts
		on r20.r20_ente = ts.ente 
		and r20.r20_numero_tarjeta = ts.cuenta
	group by r20_numero_tarjeta, r20_tipo_tarjeta, r20_ente
	having  r20_fecha_corte = max( r20_fecha_corte)
	
	create index i_tmp_r20visa_01 on #tmp_r20visa (r20_ente,r20_numero_tarjeta)
	update index statistics #tmp_r20visa 
	
	--Temporal de datos del r21
	if object_id('tempdb.dbo.#tmp_r21visa') is not null
	begin
		drop table #tmp_r21visa
	end
	
	select 
		r21_capital_consumo as capital_consumo, --capital de consumo
		r21_interes_consumo as TEA, --TEA
		r21_estado_ope as estado_operacion, --estado de operacion
		r21_tipo_credito as forma_pago, --forma pago
		r21_capital_xvenc_1_30d as capital_x_vencer_1_30d, --capital por vencer de 1 a 30 días
		r21_capital_xvenc_1_3m as capital_x_vencer_31_90d, --capital por vencer de 31 a 90 días
		r21_capital_xvenc_3_6m as capital_x_vencer_91_180d, --capital por vencer de 91 a 180 días
		r21_capital_xvenc_6_12m as capital_x_vencer_181_360d, --capital por vencer de 181 a 360 días
		r21_capital_xvenc_12mas as capital_x_vencer_360mas, --capital por vencer de más de 360 días
		r21_costo_operativo as costo_operativo_x_vencer, --costos operativos por vencer
		r21_ina_1_30d as no_devenga_interes_1_30d, --valor que no devenga intereses de 1 a 30 días
		r21_ina_1_3m as no_devenga_interes_31_90d, --valor que no devenga intereses de 31 a 90 días
		r21_ina_3_6m as no_devenga_interes_91_180d, --valor que no devenga intereses de 91 a 180 días
		r21_ina_6_12m as no_devenga_interes_181_360d, --valor que no devenga intereses de 181 a 360 días
		r21_ina_12mas as no_devenga_interes_360mas, --valor que no devenga intereses de más de 360 días
		r21_capital_venc_1_30d as capital_vencido_1_30d, --capital vencido de 1 a 30 días 
		r21_capital_venc_1_3m as capital_vencido_31_90d, --capital vencido de 31 a 90 días 
		r21_capital_venc_3_6m as capital_vencido_91_180d, --capital vencido de 91 a 180 días 
		r21_capital_venc_6_12m as capital_vencido_181_360d, --capital vencido de  181 a 360 días
		r21_capital_venc_mas12m as capital_vencido_360mas, --capital vencido de más de 360 días 
		r21_capital_venc_2_3m as capital_vencido_181_270d, --capital vencido de 181 a 270 días
		r21_capital_venc_mas9m as capital_vencido_270mas, --capital vencido de más de 270 días 
		r21_interes_venc_1_30d as interes_vencido_1_30d, --interés vencido más de 1 a 30 días
		r21_interes_venc_1_2m as interes_vencido_31_60d, --interés vencido de 31 a 60 días
		r21_interes_venc_3_6m as interes_vencido_61_90d, --interés vencido de 61 a 90 días
		r21_interes_venc_6_9m as interes_vencido_91_180d, --interés vencido de 91 a 180 días
		r21_interes_venc_2_3m as interes_vencido_181_270d, --interés vencido de 181 a 270 días
		r21_interes_venc_mas9m as interes_vencido_270mas, --interés vencido de más de 270 días
		r21_costos_operativos_v as costo_operativo_vencido, --total costos operativos vencidos
		r21_interes_mora as interes_sobre_mora, --interés sobre mora
		r21_valor_demanda as valor_demanda_judicial, --valor en demanda judicial
		r21_cartera_castigada as cartera_castigada, --cartera castigada
		r21_obj_fidei as objeto_fideicomiso, --objeto del fideicomiso
		r21_situacion_ope as situacion_operacion, --situación de la operación
		r21_toperacion as tipo_operacion, --tipo de operación
		r21_imp_solca_concesion as contribucion_cancer, --Contribución para atención integral del cáncer
		r21_fecha_transf_ven as fecha_transferencia, --Fecha de transferencia a cuentas vencidas
		r21_int_acum_x_cobrar as interes_acumulado_x_cobrar, --Intereses acumulados por cobrar
		r21_int_reversado as interes_reversado, --Intereses reversados
		r21_numero_tarjeta, --cuenta
		r21_ente
	into #tmp_r21visa
	from cob_super..cs_r21visa r21
	inner join #tmp_tarjeta_segmento ts
		on r21.r21_ente = ts.ente 
		and r21.r21_numero_tarjeta = ts.cuenta
	where r21_fecha_corte = @e_fecha_proceso
	
	create index i_tmp_r21visa_01 on #tmp_r21visa (r21_ente,r21_numero_tarjeta)
	update index statistics #tmp_r21visa 
	
	--Temporal de datos del r22
	if object_id('tempdb.dbo.#tmp_r22visa') is not null
	begin
		drop table #tmp_r22visa
	end
	
	select 
		r22_dias_morosidad as dias_morosidad,
		r22_calificacion as calificacion_propia,
		r22_calif_homologada as calificacion_homologada,
		r22_numero_tarjeta,
		r22_ente
	into #tmp_r22visa
	from cob_super..cs_r22visa r22
	inner join #tmp_tarjeta_segmento ts
		on r22.r22_numero_tarjeta =  ts.cuenta
		and r22.r22_ente = ts.ente 
	where r22_fecha_corte = @e_fecha_proceso
	
	create index i_tmp_r22visa_01 on #tmp_r22visa (r22_ente,r22_numero_tarjeta)
	update index statistics #tmp_r22visa 
	
	insert into db_general..tcr_tmp_reporte_auxiliar (identificacion
		,nombre
		,cuenta
		,tipo_tarjeta
		,afinidad
		,fecha_apertura
		,fecha_vencimiento
		,estado_cuenta
		,estado_tarjeta
		,cupo
		,segmento
		,situacion_laboral
		,ventas_mensual
		,ventas_anual
		,numero_adicionales
		,capital_consumo
		,TEA
		,estado_operacion
		,forma_pago
		,capital_x_vencer_1_30d
		,capital_x_vencer_31_90d
		,capital_x_vencer_91_180d
		,capital_x_vencer_181_360d
		,capital_x_vencer_360mas
		,costo_operativo_x_vencer
		,no_devenga_interes_1_30d
		,no_devenga_interes_31_90d
		,no_devenga_interes_91_180d
		,no_devenga_interes_181_360d
		,no_devenga_interes_360mas
		,capital_vencido_1_30d
		,capital_vencido_31_90d
		,capital_vencido_91_180d
		,capital_vencido_181_360d
		,capital_vencido_360mas
		,capital_vencido_181_270d
		,capital_vencido_270mas
		,interes_vencido_1_30d
		,interes_vencido_31_60d
		,interes_vencido_61_90d
		,interes_vencido_91_180d
		,interes_vencido_181_270d
		,interes_vencido_270mas
		,costo_operativo_vencido
		,interes_sobre_mora
		,valor_demanda_judicial
		,cartera_castigada
		,objeto_fideicomiso
		,situacion_operacion
		,tipo_operacion
		,contribucion_cancer
		,fecha_transferencia
		,interes_acumulado_x_cobrar
		,interes_reversado
		,dias_morosidad
		,calificacion_propia
		,calificacion_homologada)
	select 
		identificacion,
		nombre,
		cuenta,
		tipo_tarjeta,
		afinidad,
		fecha_apertura,
		fecha_vencimiento,
		estado_cuenta,
		estado_tarjeta,
		cupo,
		isnull(segmento                   ,''),
		isnull(situacion_laboral          ,''),
		isnull(ventas_mensual             ,0 ),
		isnull(ventas_anual               ,0 ),
		isnull(numero_adicionales         ,0 ),
		isnull(capital_consumo            ,0 ),
		isnull(TEA                        ,0 ),
		isnull(estado_operacion           ,''),
		isnull(forma_pago                 ,''),
		isnull(capital_x_vencer_1_30d     ,0 ),
		isnull(capital_x_vencer_31_90d    ,0 ),
		isnull(capital_x_vencer_91_180d   ,0 ),
		isnull(capital_x_vencer_181_360d  ,0 ),
		isnull(capital_x_vencer_360mas    ,0 ),
		isnull(costo_operativo_x_vencer   ,0 ),
		isnull(no_devenga_interes_1_30d   ,0 ),
		isnull(no_devenga_interes_31_90d  ,0 ),
		isnull(no_devenga_interes_91_180d ,0 ),
		isnull(no_devenga_interes_181_360d,0 ),
		isnull(no_devenga_interes_360mas  ,0 ),
		isnull(capital_vencido_1_30d      ,0 ),
		isnull(capital_vencido_31_90d     ,0 ),
		isnull(capital_vencido_91_180d    ,0 ),
		isnull(capital_vencido_181_360d   ,0 ),
		isnull(capital_vencido_360mas     ,0 ),
		isnull(capital_vencido_181_270d   ,0 ),
		isnull(capital_vencido_270mas     ,0 ),
		isnull(interes_vencido_1_30d      ,0 ),
		isnull(interes_vencido_31_60d     ,0 ),
		isnull(interes_vencido_61_90d     ,0 ),
		isnull(interes_vencido_91_180d    ,0 ),
		isnull(interes_vencido_181_270d   ,0 ),
		isnull(interes_vencido_270mas     ,0 ),
		isnull(costo_operativo_vencido    ,0 ),
		isnull(interes_sobre_mora         ,0 ),
		isnull(valor_demanda_judicial     ,0 ),
		isnull(cartera_castigada          ,0 ),
		isnull(objeto_fideicomiso         ,''),
		isnull(situacion_operacion        ,''),
		isnull(tipo_operacion             ,''),
		isnull(contribucion_cancer        ,0 ),
		fecha_transferencia,
		isnull(interes_acumulado_x_cobrar ,0 ),
		isnull(interes_reversado          ,0 ),
		isnull(dias_morosidad             ,0 ),
		isnull(calificacion_propia        ,''),
		isnull(calificacion_homologada    ,'')
	from #tmp_tarjeta_segmento ts
	left join #tmp_r20visa r20 
		on ts.ente = r20.r20_ente 
		and ts.cuenta = r20.r20_numero_tarjeta
	left join #tmp_r21visa r21 
		on ts.ente = r21.r21_ente
		and ts.cuenta = r21.r21_numero_tarjeta
	left join #tmp_r22visa r22
		on ts.ente = r22.r22_ente
		and ts.cuenta = r22.r22_numero_tarjeta	
		
	select *
	from db_general..tcr_tmp_reporte_auxiliar
				
end
go

if exists(select 1 from sysobjects where name='pa_tc_crpt_aux_tarjeta' and type = 'P')
	PRINT '== CREATE PROCEDURE pa_tc_crpt_aux_tarjeta *OK* =='
else
	PRINT '<<< CREATE PROCEDURE pa_tc_crpt_aux_tarjeta -- ERROR -- >>>'
go
