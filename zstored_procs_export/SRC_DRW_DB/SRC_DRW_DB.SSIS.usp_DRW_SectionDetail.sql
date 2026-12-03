-- Database: SRC_DRW_DB
-- Schema: SSIS
-- Procedure: usp_DRW_SectionDetail


CREATE PROCEDURE SSIS.usp_DRW_SectionDetail

AS 

	/*****************************************************************************
	**		Name:	SSIS.usp_DRW_SectionDetail


			 07/24/2009	rmotiani
			 10/12/2012 Tom Pickrell remove join to branch table
			 11/27/2012 Tom Pickrell Update proc for subid >= 1000000
			 1/2/13		rmm				proc template
			 1/30/13	tap				performance tune
			 2/6/13		tap				add puc code
			 2/15/13	tap				truncate tables DRW_RISK_LOC_STATE & DRW_RISK_LOC_STATE_FINAL
			 2/18/14	tap				get original currency and exchange rate from submission cdc table
			 3/11/14	tap				Add coding for PLCY_SD_RECUR_FLG flag
			 7/29/15	tap				Add NON_RENEWABLE_INDICATOR check for PLCY_SD_RECUR_FLG flag

		11/03/2015	Edwin I.		Removed Merge function and Modified Script with Delete & Insert

	**
	**************************************************************************************************/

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

			truncate table src_drw_db.dbo.DRW_RISK_LOC_STATE
			truncate table src_drw_db.dbo.DRW_RISK_LOC_STATE_FINAL
			truncate table src_drw_db.dbo.DRW_PLCY_SD_RECUR_FLG

			insert into src_drw_db.dbo.DRW_RISK_LOC_STATE
			select distinct case when len(policy_subid) < 6 then replicate('0',6-len(policy_subid)) + policy_subid else policy_subid end as policy_subid, policy_account_state
			from src_drw_db.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC

			insert into src_drw_db.dbo.DRW_RISK_LOC_STATE_FINAL
			select distinct policy_subid, count(policy_account_state) as counter
			from  src_drw_db.dbo.DRW_RISK_LOC_STATE
			group by policy_subid
			having count(policy_account_state) > 1

			insert into src_drw_db.dbo.DRW_PLCY_SD_RECUR_FLG
			SELECT subid as rf_SUBID,CASE when NON_RENEWABLE_INDICATOR = 'Yes' then 'No' else
					  CASE when NEW_BUSINESS_RUNOFF = 'Yes' then 'No' else
					  CASE
						 WHEN EXISTS
								 (SELECT 1
									FROM SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC
								   WHERE policy_subid = case when len(V_EDW_SUBMISSION_FULL_WITH_CDC.subid) < 6 then replicate('0',6-len(V_EDW_SUBMISSION_FULL_WITH_CDC.subid)) + V_EDW_SUBMISSION_FULL_WITH_CDC.subid else V_EDW_SUBMISSION_FULL_WITH_CDC.subid end
										 AND policy_trx_reason in ('Run Off','Process ERP','Process Unlimited ERP'))
						 THEN 'No' ELSE 'Yes' END END END AS PLCY_SD_RECUR_FLG
				 FROM SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC


--	EDW_Staging.dbo.MAP_DRW_SECTIONDETAIL

		
			DELETE EDW_Staging.dbo.MAP_DRW_SECTIONDETAIL WHERE PolicyCode LIKE 'CLM%'

			DELETE FROM   EDW_Staging.dbo.MAP_DRW_SECTIONDETAIL 
			WHERE  PolicyCode IN (SELECT  DISTINCT CASE   WHEN  LEN(subid) < 6 THEN  REPLICATE('0',6-LEN(subid)) + subid ELSE  subid END AS subid FROM  SRC_DRW_DB.dbo.V_EDW_SUBMISSION_delta )


					INSERT INTO EDW_Staging.dbo.MAP_DRW_SECTIONDETAIL
					SELECT 
							[PolicyCode]						= CASE  WHEN LEN(subid) < 6 THEN  REPLICATE('0',6-LEN(subid)) + subid ELSE subid end,
							[SectionCode]						= CASE  WHEN LEN(subid) < 6 THEN  REPLICATE('0',6-LEN(subid)) + subid ELSE subid END + '01',
							[SectionDetailCode]					= CASE  WHEN rl.policy_account_state is null THEN  
																	   CASE  WHEN LEN(subid) < 6 THEN  REPLICATE('0',6-LEN(subid)) + subid ELSE subid END + '01001' 
																  ELSE CASE  WHEN LEN(subid) < 6 THEN  REPLICATE('0',6-LEN(subid)) + subid ELSE subid END + '01001' + rl.policy_account_state end,
							[SectionDetailName]					= 'Liability - Single Section',
							[SectionDetailEndorsementNumber]	= '000',
							[SectionDetailEndorsementStartDate] = subeffdate,
							[SectionDetailEndorsementEndDate]	= subexpdate,
							[ProductCode]						= upper(left(replace(replace(replace(replace(productcode,' ',''),'/',''),'-',''),'&',''),25)),
							[LOBCode]							= ISNULL(lob.LOB_CD,'-9999'), -- check
							[PUCCode]							= ISNULL(pol.PUC_CODE, '-9999'),
							[PLCY_SD_RSK_LOC_CD]				= ins.domicileregion,
							[PLCY_SD_AREA_2_CD]					= ins.domicilecountry,
							[PLCY_SD_AREA_3_CD]					= CASE  WHEN rl.policy_account_state is null THEN  ins.DomicileState ELSE rl.policy_account_state end,
							[PLCY_SD_GEO_CLASS_CD]				= 'NAMR',
							[ProductGroup_SectionCode]			= ISNULL(lob.SectionCode,'-9999'), -- check
							[Kalido_TransactionDateTime]		= subeffdate,
							[OriginalCurrency]					= ORIGINAL_CURRENCY_CODE,
							[Aggregate_Liability_Limit]			= subagglimit,
							[Aggregate_Liability_PartOf]		= subpartoflimit,
							[Aggregate_Liability_Attach]		= subattachpoint,
							[Aggregate_Liability_Defense_InOut]	= subdefenseivo,
							[AGG_Retention]						= subexcess_primaryretention,
							[Occurrence_Limit]					= subindlimit,
							[Occurrence_PartOf]					= subpartoflimit,
							[Occurrence_Attachment]				= subattachpoint,
							[Occurrence_ExchangeRate]			= EXCHANGE_RATE,
							[Occurrence_Defense_InOut]			= subdefenseivo,
							[Total_AWAC_Prem_Orig]				= CASE  WHEN EXCHANGE_RATE = '1' THEN  subpremium ELSE cast(cast(subpremium as decimal(38,15))/cast(EXCHANGE_RATE as decimal(38,15)) as decimal(20,2)) end,
							[Total_AWAC_Prem_USD]				= subpremium,
							PLCY_SD_FLG_5						= ISNULL(HAZARDGROUP,'Uncoded'),
							INDUSTRY_CLASS						= ISNULL(INDUSTRYCLASS,'Uncoded'),
							PLCY_SD_RECUR_FLG                   = ISNULL(recur_flg.PLCY_SD_RECUR_FLG,'No')

					FROM  SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC			as pol

						LEFT OUTER JOIN  EDW_Staging.dbo.MAP_DRW_ASSURED		as ins			ON 'DRA' + pol.subaccid = ins.companycode
						LEFT OUTER JOIN  SRC_DRW_DB.dbo.MAP_LOB_DRAGON			as lob			ON pol.subedwlob = lob.LOB_CD
						LEFT OUTER JOIN  SRC_DRW_DB.dbo.DRW_RISK_LOC_STATE		as rl			ON CASE  WHEN LEN(pol.subid) < 6 THEN  REPLICATE('0',6-LEN(pol.subid)) + pol.subid ELSE pol.subid END = rl.policy_subid
						LEFT OUTER JOIN  SRC_DRW_DB.dbo.DRW_PLCY_SD_RECUR_FLG	as recur_flg	ON pol.SUBID = recur_flg.rf_SUBID

					WHERE pol.SUBID IN (SELECT DISTINCT SUBID FROM SRC_DRW_DB.dbo.V_EDW_SUBMISSION_delta)

 
 -- EDW_STAGING.dbo.STG_CBE_SectionDetail_DRW
 
			DELETE FROM EDW_STAGING.dbo.STG_CBE_SectionDetail_DRW WHERE PolicyCode LIKE 'CLM%'

			DELETE FROM   EDW_STAGING.dbo.STG_CBE_SectionDetail_DRW 
				WHERE  PolicyCode IN (SELECT  DISTINCT CASE   WHEN  LEN(subid) < 6 THEN  REPLICATE('0',6-LEN(subid)) + subid ELSE  subid END AS subid FROM  SRC_DRW_DB.dbo.V_EDW_SUBMISSION_delta )


					INSERT INTO EDW_STAGING.dbo.STG_CBE_SectionDetail_DRW
					   (
							PolicyCode,						
							SectionCode,						
							SectionDetailCode,					
							SectionDetailName,					
							SectionDetailEndorsementNumber,	
							SectionDetailEndorsementStartDate, 
							SectionDetailEndorsementEndDate,	
							ProductCode,						
							LOBCode,							
							PUCCode,							
							PLCY_SD_RECUR_FLG,				
							PLCY_SD_RSK_LOC_CD,				
							PLCY_SD_AREA_2_CD,					
							PLCY_SD_AREA_3_CD,					
							PLCY_SD_GEO_CLASS_CD,				
							ProductGroup_SectionCode,			
							Kalido_TransactionDateTime,		
							OriginalCurrency,					
							Aggregate_Liability_Limit,			
							Aggregate_Liability_PartOf,		
							Aggregate_Liability_Attach,		
							Aggregate_Liability_Defense_InOut,	
							AGG_Retention,						
							Occurrence_Limit,					
							Occurrence_PartOf,					
							Occurrence_Attachment,				
							Occurrence_ExchangeRate,			
							Occurrence_Defense_InOut,			
							Total_AWAC_Prem_Orig,				
							Total_AWAC_Prem_USD,
							PLCY_SD_FLG_5,
							Industry_Class,
							SUBAUTOATTACH,
							SUBAUTOPRIMARYLIMIT,
							SUBPREMOPSATTACH,
							SUBPREMOPSPRIMARYLIMIT,
							SUBPRODUCTSATTACH,
							SUBPRODUCTSPRIMARYLIMIT,
							SUBPOLLUTIONATTACH,
							SUBPOLLUTIONPRIMARYLIMIT,
							join_PolicyCode
						)
						SELECT 
							sd.PolicyCode,						
							sd.SectionCode,						
							sd.SectionDetailCode,					
							sd.SectionDetailName,					
							sd.SectionDetailEndorsementNumber,	
							sd.SectionDetailEndorsementStartDate, 
							sd.SectionDetailEndorsementEndDate,	
							sd.ProductCode,						
							sd.LOBCode,							
							sd.PUCCode,							
							sd.PLCY_SD_RECUR_FLG,				
							sd.PLCY_SD_RSK_LOC_CD,				
							sd.PLCY_SD_AREA_2_CD,					
							sd.PLCY_SD_AREA_3_CD,					
							sd.PLCY_SD_GEO_CLASS_CD,				
							sd.ProductGroup_SectionCode,			
							sd.Kalido_TransactionDateTime,		
							sd.OriginalCurrency,					
							sd.Aggregate_Liability_Limit,			
							sd.Aggregate_Liability_PartOf,		
							sd.Aggregate_Liability_Attach,		
							sd.Aggregate_Liability_Defense_InOut,	
							sd.AGG_Retention,						
							sd.Occurrence_Limit,					
							sd.Occurrence_PartOf,					
							sd.Occurrence_Attachment,				
							sd.Occurrence_ExchangeRate,			
							sd.Occurrence_Defense_InOut,			
							sd.Total_AWAC_Prem_Orig,				
							sd.Total_AWAC_Prem_USD,
							sd.PLCY_SD_FLG_5,
							sd.Industry_Class, 
							CAST(pol.SUBAUTOATTACH as BIGINT) AS SUBAUTOATTACH,
							CAST(pol.SUBAUTOPRIMARYLIMIT as BIGINT) AS SUBAUTOPRIMARYLIMIT,
							CAST(pol.SUBPREMOPSATTACH as BIGINT) AS SUBPREMOPSATTACH,
							CAST(pol.SUBPREMOPSPRIMARYLIMIT as BIGINT) AS SUBPREMOPSPRIMARYLIMIT,
							CAST(pol.SUBPRODUCTSATTACH as BIGINT) AS SUBPRODUCTSATTACH,
							CAST(pol.SUBPRODUCTSPRIMARYLIMIT as BIGINT) AS SUBPRODUCTSPRIMARYLIMIT,
							CAST(pol.SUBPOLLUTIONATTACH as BIGINT) AS SUBPOLLUTIONATTACH,
							CAST(pol.SUBPOLLUTIONPRIMARYLIMIT as BIGINT) AS SUBPOLLUTIONPRIMARYLIMIT,
							'D' + sd.PolicyCode AS join_PolicyCode
						FROM  EDW_Staging.dbo.MAP_DRW_SECTIONDETAIL as sd
								INNER JOIN EDW_Staging.dbo.MAP_DRW_POLICY as pol
								ON sd.policycode = pol.policycode 

						WHERE sd.PolicyCode IN (SELECT distinct case when LEN(subid) < 6 then REPLICATE('0',  6 - LEN(subid)) + subid else subid end FROM SRC_DRW_DB.dbo.V_EDW_SUBMISSION_delta)


		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM   etl.dbo.DAY WHERE  today = 1)    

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

