-- Database: EDW_Staging
-- Schema: SSIS
-- Procedure: usp_STG_Map_Policy_Direct_RI_Update


CREATE PROCEDURE [SSIS].[usp_STG_Map_Policy_Direct_RI_Update]
AS 

	/*****************************************************************************
	**		Name:	SSIS.usp_STG_Map_Policy_Direct_RI_Update
	**		Desc:	<Update RI and Map Direct Tables>
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		<01/22/2010> <Ferdinand GACER> 
	**		12/31/12	rmm				proc template, removed ALTER TABLE MPD
	**		01/30/13	tap				performance tune
	**		11/18/15	tap				remove updates to the att_plcy_edw table, as that table gets truncated and rebuilt later and these updates are applied then
	**		12/10/15	tap				add where map.be_id not like 'D%' clause to broker updates
	**
	******************************************************************************/

    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 

			IF  EXISTS (SELECT 1 FROM EDW_PREPROD.sys.indexes WHERE object_id = OBJECT_ID(N'EDW_PREPROD.dbo.MAP_POLICY_DIRECT') AND name = N'idx_map_plcy_plcy_nbr')
				BEGIN
					ALTER INDEX idx_map_plcy_plcy_nbr ON EDW_PREPROD.dbo.MAP_POLICY_DIRECT REBUILD
					WITH (SORT_IN_TEMPDB = ON, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80, ONLINE = OFF)
				END
			ELSE
				BEGIN
					CREATE NONCLUSTERED INDEX idx_map_plcy_plcy_nbr ON EDW_PREPROD.dbo.MAP_POLICY_DIRECT (PLCY_NBR)
					INCLUDE (BE_ID,RISK_LOC_ST_NAME,RISK_LOC_ST_CD,ASSMD_DIRECT_NAME,ASSMD_DIRECT_CD,RENEW_BUS,RENEW_BUS_NAME,RENEW_BUS_CD) 
					WITH (MAXDOP = 8, PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, SORT_IN_TEMPDB = ON, IGNORE_DUP_KEY = OFF, DROP_EXISTING = OFF, ONLINE = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [Indexes]
				END

			-- BEGIN FIXES FOR BAD DATA FROM GENIUS
			-- Risk Location Update PA as per Murzena for US Stat reporting June 23, 2008
			UPDATE 
				EDW_PREPROD.dbo.MAP_POLICY_DIRECT
			SET
				RISK_LOC_ST='28486306',
				RISK_LOC_ST_NAME='PENNSYLVANIA',
				RISK_LOC_ST_CD='PA'
			WHERE
				PLCY_NBR IN ('U005820388/001')


			-- Risk Location Update LA as per Murzena for US Stat reporting June 23, 2008
			UPDATE 
				EDW_PREPROD.dbo.MAP_POLICY_DIRECT
			SET
				RISK_LOC_ST='28679048',
				RISK_LOC_ST_NAME='LOUISIANA',
				RISK_LOC_ST_CD='LA'
			WHERE
				PLCY_NBR IN ('U004162302/001')


			UPDATE 
				EDW_PREPROD.dbo.MAP_POLICY_DIRECT
			SET
				RISK_LOC_ST='28486281',
				RISK_LOC_ST_NAME='MICHIGAN',
				RISK_LOC_ST_CD='MI'
			WHERE
				PLCY_NBR IN ('C000470/006' , 'C000470/007')


			delete from 
			EDW_PREPROD.dbo.MAP_POLICY_DIRECT
			where PROD_CD in ('AWRIP','AWRIX','AWRIXQ','AWRIPQ','RISUR','AWARP','AWARX')


			update edw_preprod.dbo.map_policy_direct
			set 
			risk_loc_st = '28606239',
			RISK_LOC_ST_NAME = 'CONNECTICUT',
			RISK_LOC_ST_CD='CT'
			from EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol
			where pol.PLCY_NBR in (
			'C010246/001' -- ct
			) and risk_loc_st <> '$NOOID'


			update edw_preprod.dbo.map_policy_direct
			set 
			risk_loc_st = '28544716',
			RISK_LOC_ST_NAME = 'TEXAS',
			RISK_LOC_ST_CD='TX'
			from EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol
			where pol.PLCY_NBR in (
			'C010258/001' -- tx
			) and risk_loc_st <> '$NOOID'


			-- assumed direct fix
			update EDW_PREPROD.dbo.MAP_POLICY_DIRECT
			set ASSMD_DIRECT_NAME = 'Direct',
			ASSMD_DIRECT = '6829482',
			assmd_DIRECT_CD = 'D'
			from EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol
			where pol.PLCY_NBR in (
			'P010802/001'
			)


			-- EARNINGS FIXES
			update EDW_preprod.dbo.MAP_POLICY_direct
			set 
			plcy_stat_cd = 'CL',
			plcy_stat_name = 'Booked',
			plcy_stat = '7057556',
			exp__1 = '07/01/2009'
			where plcy_nbr = 'C000470/007'


			update EDW_preprod.dbo.MAP_POLICY_direct
			set 
			exp__1 = '09/23/2013'
			where plcy_nbr = 'C010323/001'


			update EDW_preprod.dbo.MAP_POLICY_direct
			set 
			plcy_stat_cd = 'CL',
			plcy_stat_name = 'Booked',
			plcy_stat = '7057556',
			exp__1 = '09/23/2013'
			where plcy_nbr = 'ST00254/001'


			update EDW_preprod.dbo.MAP_POLICY_direct
			set 
			exp__1 = '09/16/2009'
			where plcy_nbr = 'U001977795/001'


			update EDW_preprod.dbo.MAP_POLICY_direct
			set 
			plcy_stat_cd = 'CL',
			plcy_stat_name = 'Booked',
			plcy_stat = '7057556',
			exp__1 = '07/11/2013'
			where plcy_nbr = 'U007183868/001'


			update EDW_preprod.dbo.MAP_POLICY_direct
			set 
			plcy_stat_cd = 'CL',
			plcy_stat_name = 'Booked',
			plcy_stat = '7057556',
			exp__1 = '05/15/2013'
			where plcy_nbr = 'U007184545/001'


			-- tom quinn 26 jan 2009
			update edw_preprod.dbo.map_policy_direct
			set 
			risk_loc_st = '28447234',
			RISK_LOC_ST_NAME = 'CALIFORNIA',
			RISK_LOC_ST_CD='CA'
			from EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol
			where pol.PLCY_NBR in (
			'C008743/002' -- ct
			) and risk_loc_st <> '$NOOID'


			-- broker group
			update edw_preprod.dbo.map_policy_direct
			set 
			highlvl_brkrgrp_name = [BrokerGroupRegion] ,
			highlvl_brkrgrp_cd = [RBGCode] ,
			highlvl_brkrgrp = [RBGCode],
			brkrgrp_name = [MasterBrokerGroup],
			brkrgrp_cd = [BGCode],
			brkrgrp = [BGCode]
			from edw_preprod.dbo.map_policy_direct map
			left outer join [EDW_Staging].[dbo].[MAP_BROKER_GROUPS] grp 
			on brkr_cd = brokercode collate database_default
            where map.be_id not like 'D%'


			-- update broker states
			update edw_preprod.dbo.map_policy_direct
			set brkr_st = upper(st.[State Name])
			from edw_preprod.dbo.map_policy_direct map
			inner join edw_preprod.dbo.lookup_stat_admitted_states st
			on st.[Genius State Code] = map.brkr_addr_ln_4 
            where map.be_id not like 'D%'
			and brkr_st = 'Uncoded'
			and brch_grp_name = 'USA'
			and len(brkr_addr_ln_4)=2


			-- update dept to be P1LX where dept = P1 and LOB = P1LX
			Update EDW_PREPROD.dbo.MAP_POLICY_DIRECT
			Set 
			plcy_prod_dept = '31154459',
			plcy_prod_dept_name	= 'Lexington MGA',
			plcy_prod_dept_cd =	'P1LX'
            where be_id not like 'D%'
			and plcy_prod_dept_cd= 'P1' 
			and plcy_lob_cd = 'P1LX'


			-- 6 pols fix
			if exists (select * from EDW_Staging.dbo.sysobjects where name = 'tmp_6polsfixlob')
			drop table [EDW_Staging].[dbo].tmp_6polsfixlob

			select 
			maporf as PolicyNumber, mamanu+mamase as Policycode, 
			ltrim(rtrim(sfc1cd)) as DeptCode, 
			ltrim(rtrim(c1c1ds)) as DeptName,
			ltrim(rtrim(sfc2cd)) as LOBCode,
			ltrim(rtrim(c2c2ds)) as LOBName
			into [EDW_Staging].[dbo].tmp_6polsfixlob
			from src_genius_db.dbo.zumadf00_master zuma
			inner join src_genius_db.dbo.zusfdf00_sectiondetail zusf
			on zuma.mamanu=sfmanu and zuma.mamase=zusf.sfmase
			inner join src_genius_db.dbo.ZHC1DF00_Class1 c1 on c1.c1c1cd = sfc1cd
			inner join src_genius_db.dbo.ZHC2DF00_Class2 c2 on c2.c2c2cd = sfc2cd
			where maporf in (
			'C011804/001', 'P005826/004', 'P002887/006', 'P004303/005', 'C011802/001', 'C011803/001'  )


			update edw_preprod.dbo.MAP_POLICY_DIRECT
			set 
			plcy_prod_dept		= kaldept.be_id ,
			plcy_prod_dept_name	= lob.DeptName,	
			plcy_prod_dept_cd	= lob.DeptCode,
			plcy_lob_name		= lob.lobname,
			plcy_lob_cd			= lob.lobcode,
			plcy_lob			= kallob.be_id
			from EDW_PREPROD.dbo.MAP_POLICY_DIRECT map
			inner join [EDW_Staging].[dbo].tmp_6polsfixlob lob on map.plcy_nbr = lob.POlicyNumber collate database_default
			inner join edw_preprod.dbo.att_plcy_lob kallob on lob.lobcode = kallob.plcy_lob_cd collate database_default and kallob.end_date = '12/31/9999'
			inner join edw_preprod.dbo.att_plcy_prod_dept kaldept on lob.deptcode = kaldept.plcy_prod_dept_cd collate database_default and kaldept.end_date = '12/31/9999'
			where
			 map.plcy_nbr in (
			'C011804/001',
			'P005826/004',
			'P002887/006',
			'P004303/005',
			'C011802/001',
			'C011803/001' 
			)

			-- END FIXES FOR BAD DATA FROM GENIUS

						
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
           @pn_rows_processed = @vn_rows_processed,
           @pdt_data_datetime = @vdt_data_datetime,
           @pdt_process_start_datetime = @vdt_process_start_datetime,
           @pdt_process_end_datetime = @vdt_process_end_datetime,
           @pn_error_number = @vn_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

