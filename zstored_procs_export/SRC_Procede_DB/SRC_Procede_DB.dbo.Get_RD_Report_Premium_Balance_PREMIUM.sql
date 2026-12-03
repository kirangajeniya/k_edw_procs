-- Database: SRC_Procede_DB
-- Schema: dbo
-- Procedure: Get_RD_Report_Premium_Balance_PREMIUM

/*****************************************************************************
	**01182022 Masha Shtaveman - Procede RD Monitoring process, called from package PKG_ETL_Procede_Monitor_RD.dtsx
	******************************************************************************/

CREATE PROCEDURE dbo.Get_RD_Report_Premium_Balance_PREMIUM

AS 
    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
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

	/*
	If data is valid and there is something to do... 
	*/
	DECLARE @RD_Monitor_Control_Date DateTime
    BEGIN TRY 

        BEGIN TRANSACTION 

		SELECT @RD_Monitor_Control_Date = RD_Monitor_Control_Date FROM src_procede_db.dbo.RD_Monitor_Control_Date

   			;
			WITH CTE as(
			Select 'PRMIUM' as Source
				,cast(ATI.TRANSACTION_INSURER_CODE as varchar(30)) Inward_Risk_Corp_ID
				,MPD.PLCY_NBR As Inward_Risk_ID
				,convert(date, MPD.INCEPT__1) EffectiveDeta
				,sum(RDU.PREMIUM)  Amount
				,cast (ORGCUR.ORIG_CURR_CD as varchar(30)) Currency_Code
			From EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
			Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU -- Get Premium Transactions
				on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
			Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT -- GEt Accounting Dates
				on MT.BE_ID = RDU.ACCOUNTING_DAY__OID
			lEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
				on ORGCUR.BE_ID = RDU.ORIG_ORIG_CURR_OID
			Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- GEt Entry Date
				ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
			Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW ATI
				on ATI.BE_ID = RDU.TRANSACTION_INSURER_OID and ATI.END_DATE = '12/31/9999'
			JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW ATL 
				ON RDU.TRANSACTION_LOB_OID = ATL.BE_ID AND ATL.END_DATE ='12/31/9999'
			WHERE RDU.source_key  IN (5,6,7)  --PREMIUM 
			AND isNull(RDU.PREMIUM,0) != 0
			And (MPD.INCEPT__1 >= '04/01/2020' )  
			And ( 
				(RDU.TXN_PROD_DEPT_CD IN ('C8', 'C8H', 'CMOT', 'CWC','C8FAS','C8L') )
				OR
				(RDU.TXN_PROD_DEPT_CD IN ('CP1' ,'PP2')
				AND 
				ATL.TRANSACTION_LINE_OF_BUSIN IN ('CAP','CIT','CSV','WWC','CMCS_HK','CMCC_HK','CMC_HK','AEC_HK','PWW'))
			)
			   and MT.K2PERIOD_oF_TIME >= @RD_Monitor_Control_Date
			   And MT_TD.K2PERIOD_oF_TIME<=(
					Select MAX(EDWDataEndDate) EndDate from ETL.Procede.InwardBridge_Control
								Where SourceSystem ='ALL' And BridgeType_ID = 2 And RecordCount <> 0)
						GROUP BY  ATI.TRANSACTION_INSURER_CODE 
				,MPD.PLCY_NBR 
				,MPD.INCEPT__1
				,ORGCUR.ORIG_CURR_CD
			--	order by MPD.PLCY_NBR
			UNION ALL
			Select 'PRMIUM' as Source
				,cast(ATI.TRANSACTION_INSURER_CODE as varchar(30)) Inward_Risk_Corp_ID
				,MPD.PLCY_NBR As Inward_Risk_ID
				,convert(date, MPD.INCEPT__1) EffectiveDeta
				,sum(RDU.PREMIUM)  Amount
				,cast (ORGCUR.ORIG_CURR_CD as varchar(30)) Currency_Code
			From EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
			Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU -- Get Premium Transactions
				on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
			Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT -- GEt Accounting Dates
				on MT.BE_ID = RDU.ACCOUNTING_DAY__OID
			lEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
				on ORGCUR.BE_ID = RDU.ORIG_ORIG_CURR_OID
			Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- GEt Entry Date
				ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
			Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW ATI
				on ATI.BE_ID = RDU.TRANSACTION_INSURER_OID and ATI.END_DATE = '12/31/9999'
			JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW ATL 
				ON RDU.TRANSACTION_LOB_OID = ATL.BE_ID AND ATL.END_DATE ='12/31/9999'
			WHERE RDU.source_key  IN (5,6,7)  --PREMIUM 
			AND isNull(RDU.PREMIUM,0) != 0
			And (MPD.INCEPT__1 >= '05/01/2020' )  
			AND (
			(RDU.TXN_PROD_DEPT_CD IN ('C2','C4PA'))
				OR
			(RDU.TXN_PROD_DEPT_CD='CP1' AND ATL.TRANSACTION_LINE_OF_BUSIN IN 
				('APAG','APAI','ADOR','AEOA','AFG','AFG_HK','APF','APB','ASD_HK','ASI_HK','ASIB_HK','PBE'))
			OR
			(RDU.TXN_PROD_DEPT_CD='PP2' AND ATL.TRANSACTION_LINE_OF_BUSIN IN ('APA_HK','APAG'))
			OR
			(RDU.TXN_PROD_DEPT_CD='CP2' AND ATL.TRANSACTION_LINE_OF_BUSIN ='APAG')
			)
			   and MT.K2PERIOD_oF_TIME >= @RD_Monitor_Control_Date
			   And MT_TD.K2PERIOD_oF_TIME<=(
					Select MAX(EDWDataEndDate) EndDate from ETL.Procede.InwardBridge_Control
								Where SourceSystem ='ALL' And BridgeType_ID = 2 And RecordCount <> 0)
					GROUP BY  ATI.TRANSACTION_INSURER_CODE 
				,MPD.PLCY_NBR 
				,MPD.INCEPT__1
				,ORGCUR.ORIG_CURR_CD
			--	order by MPD.PLCY_NBR
			UNION ALL
			Select 'PRMIUM' as Source
				,cast(ATI.TRANSACTION_INSURER_CODE as varchar(30)) Inward_Risk_Corp_ID
				,MPD.PLCY_NBR As Inward_Risk_ID
				,convert(date, MPD.INCEPT__1) EffectiveDeta
				,sum(RDU.PREMIUM)  Amount
				,cast (ORGCUR.ORIG_CURR_CD as varchar(30)) Currency_Code
			From EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
			Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU -- Get Premium Transactions
				on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
			Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT -- GEt Accounting Dates
				on MT.BE_ID = RDU.ACCOUNTING_DAY__OID
			lEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
				on ORGCUR.BE_ID = RDU.ORIG_ORIG_CURR_OID
			Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- GEt Entry Date
				ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
			Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW ATI
				on ATI.BE_ID = RDU.TRANSACTION_INSURER_OID and ATI.END_DATE = '12/31/9999'
			JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW ATL 
				ON RDU.TRANSACTION_LOB_OID = ATL.BE_ID AND ATL.END_DATE ='12/31/9999'
			WHERE RDU.source_key  IN (5,6,7)  --PREMIUM 
			AND isNull(RDU.PREMIUM,0) != 0
			And (MPD.INCEPT__1 >= '06/01/2020' ) 
				AND (
			(RDU.TXN_PROD_DEPT_CD IN ('CEAR','P1'))
			OR 
			(
			(RDU.TXN_PROD_DEPT_CD IN ( 'CP1','PP1','PP2','CP2')) 
				 AND (ATL.TRANSACTION_LINE_OF_BUSIN IN (
									'EBP' ,
									'ECL',
									'ECLA',
									'ECM' ,
									'EDM_HK',
									'EDS',
									'EFCL',
									'EFFI',
									'EPA',
									'ESP_HK',
									'FCA',
									'FCA1',
									'FCA2',
									'FCL',
									'FECL',
									'FFF', 
									'FFFR',
									'FFFS',
									'FFI_HK',
									'FHH_HK',
									'FHH', 
									'FIA', 
									'FIAR',
									'FIAS',
									'FLP' ,
									'FLPR',
									'FLPS',
									'PFF',
									'PFH',
									'PHCM',
									'PHCO',
									'PHRM',
									'PHRO',
									'PRPM',
									'PRPO',
																															'ECA', 
									'ECL' ,
									'ECLR',
									'ECLS',
									'EEA' ,
									'EPL',
									'EPL_HK',
									'EMD',
									'EMD_HK',
									'FCL_HK'))
			)) 
			   and MT.K2PERIOD_oF_TIME >= @RD_Monitor_Control_Date
			   And MT_TD.K2PERIOD_oF_TIME<=(
					Select MAX(EDWDataEndDate) EndDate from ETL.Procede.InwardBridge_Control
								Where SourceSystem ='ALL' And BridgeType_ID = 2 And RecordCount <> 0)
							GROUP BY  ATI.TRANSACTION_INSURER_CODE 
				,MPD.PLCY_NBR 
				,MPD.INCEPT__1
				,ORGCUR.ORIG_CURR_CD
				--order by MPD.PLCY_NBR
			UNION ALL
			Select 'PRMIUM' as Source
				,cast(ATI.TRANSACTION_INSURER_CODE as varchar(30)) Inward_Risk_Corp_ID
				,MPD.PLCY_NBR As Inward_Risk_ID
				,convert(date, MPD.INCEPT__1) EffectiveDeta
				,sum(RDU.PREMIUM)  Amount
				,cast (ORGCUR.ORIG_CURR_CD as varchar(30)) Currency_Code
			From EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD
			Left Outer Join EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU -- Get Premium Transactions
				on RDU.DIRECT_MSTR_PLCY_OID = MPD.BE_ID
			Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT -- GEt Accounting Dates
				on MT.BE_ID = RDU.ACCOUNTING_DAY__OID
			lEFT OUTER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORGCUR -- Get Original Currency
				on ORGCUR.BE_ID = RDU.ORIG_ORIG_CURR_OID
			Left Outer Join EDW_PREPROD.dbo.MAP_TIME MT_TD -- GEt Entry Date
				ON RDU.ENTRY_DATE_DAY__OID=MT_TD.BE_ID
			Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW ATI
				on ATI.BE_ID = RDU.TRANSACTION_INSURER_OID and ATI.END_DATE = '12/31/9999'
			JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW ATL 
				ON RDU.TRANSACTION_LOB_OID = ATL.BE_ID AND ATL.END_DATE ='12/31/9999'
			WHERE RDU.source_key  IN (5,6,7)  --PREMIUM 
			AND isNull(RDU.PREMIUM,0) != 0
			And (MPD.INCEPT__1 >= '11/01/2020' )  
			And (RDU.TXN_PROD_DEPT_CD IN ('C1','C3' ) )

			   and MT.K2PERIOD_oF_TIME >= @RD_Monitor_Control_Date
			   And MT_TD.K2PERIOD_oF_TIME<=(
					Select MAX(EDWDataEndDate) EndDate from ETL.Procede.InwardBridge_Control
								Where SourceSystem ='ALL' And BridgeType_ID = 2 And RecordCount <> 0)
						GROUP BY  ATI.TRANSACTION_INSURER_CODE 
				,MPD.PLCY_NBR 
				,MPD.INCEPT__1
				,ORGCUR.ORIG_CURR_CD

			)
			SELECT Source
				, Inward_Risk_Corp_ID
				,Inward_Risk_ID
				,EffectiveDeta
				,sum(Amount)  Amount
				,Currency_Code
			FROM CTE
			GROUP BY
				Source
				,Inward_Risk_Corp_ID
				,Inward_Risk_ID
				,EffectiveDeta
				,Currency_Code
				order by Inward_Risk_ID
	
	
							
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

