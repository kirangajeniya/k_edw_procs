-- Database: AW_SRC
-- Schema: Vault
-- Procedure: usp_Load_Vault_Audit_File_Data



CREATE  PROC [Vault].[usp_Load_Vault_Audit_File_Data]     
 
AS

/******************************************************************************   
 * NAME:	 usp_Load_Vault_Audit_File_Data                                            
 * AUTHOR:	Rana, Puneet                                          
 * DATE:    Feb 25, 2019                                               
 *                                                                                
 * DESCRIPTION:		This procedure is to Populate vault audit Table VAULT.AUDIT_DATA 
                    from AW_SRC.VAULT.Message Table.
								                                                                                                                                        
 * PARAMETERS:							
 *                                                                                       
 * USAGE:		Provide sample of how the procedure/function should be called for execution. 
					         
 *                                                                                
 * DEPENDANCIES:    Table: usp_Load_Vault_Audit_File_Data.
 *                                                                                                                                                   
 * Modification History:
 *
 * Date        Author                  SREQ         Description
 * _________________________________________________________________________
 * 02/25/2019  PuneetRana      --           Procedure Created

 ******************************************************************************/  


 	SET NOCOUNT ON
	SET XACT_ABORT ON

	DECLARE @v_process_name VARCHAR(100) , -- sproc/process doing the work
	@v_source_name VARCHAR(75) , -- source of data
	@v_last_processed_audit_key BIGINT ,
	@v_max_audit_key BIGINT ,
	@v_max_external_event_id BIGINT,
	@v_checkpoint BIGINT ,
	@v_process_start_datetime DATETIME , -- run start time
	@v_process_end_datetime DATETIME , -- run end time
	@v_rows_processed BIGINT , -- rows inserted
	@v_data_datetime DATETIME , -- data processed up to
	@v_user_message VARCHAR(8000) ,
	@v_error INT ,
	@v_error_severity INT ,
	
	@v_error_state INT, 
	@qry varchar(MAX), 
	@v_from VARCHAR(21), 
	@v_to VARCHAR(21) 

	SET @v_error = 0
	SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'        + OBJECT_NAME(@@PROCID)

	SET @v_rows_processed = 0
	SET @v_process_start_datetime = CURRENT_TIMESTAMP

	SELECT  @v_data_datetime = data_datetime,
	   @v_from = CONVERT(VARCHAR(19), data_datetime, 120),
	   @v_to = CONVERT(VARCHAR(19), GETDATE(), 120)
	FROM    etl.dbo.etl_controller
	WHERE   process_name = @v_process_name

BEGIN TRY
	BEGIN TRANSACTION

 ----------------------------------------------LOGIC to get Fileid to process from AW_SRC.VAULT.Message ---------------------------------------------------------

		SELECT  
			  DISTINCT FILE_ID 
			  INTO #FILEID 
			  FROM VAULT.AUDIT_DATA


		SELECT 
			   FILEID 
			   INTO #FILEIDTOPROCESS 
			   FROM AW_SRC.VAULT.MESSAGE 
			   WHERE TYPE = 'EDW AUDIT' 
				 AND FILEID NOT IN ( SELECT  FILE_ID FROM #FILEID )
				 --AND PICKUPDATE IS NULL

		--SELECT * FROM #FILEIDTOPROCESS

		SELECT 
			   * 
			   INTO #DATATOLOAD 
			   FROM AW_SRC.VAULT.MESSAGE --WHERE FILEID=718
			   WHERE FILEID IN (SELECT * FROM #FILEIDTOPROCESS)



----------------------------------------------------INERTING DATA INTO AW_SRC.VAULT.AUDIT_DATA -------------------------------------------------


	   	INSERT  INTO AW_SRC.Vault.Audit_Data 
		   (
			File_Id,
			Filenname ,
			POLICY_NMBR ,
			COVERAGE_ID ,
			COVERAGENAME ,
			UTEMPLATEID ,
			ITDAMOUNT ,
			EFFECTIVE_DT ,
			EXPIRATION_DT ,
			File_Receiveddate ,
			Load_Date,
			Row_Status 
			)

			     SELECT
	         a.FileId
	        ,a.FileName
			,X.n.value('(POLICY_NMBR)[1]', 'varchar(250)') POLICY_NMBR
			,X.n.value('(CoverageId)[1]', 'varchar(250)') CoverageId
			,X.n.value('(CoverageName)[1]', 'varchar(250)') CoverageName
            ,X.n.value('(UTEMPLATEID)[1]', 'varchar(250)') UTEMPLATEID 
			,CAST(X.n.value('(ITDAmount)[1]', 'varchar(250)') AS DECIMAL(18, 5)) ITDAmount
			,CONVERT(DATETIME,STUFF(STUFF(STUFF(X.n.value('(EFFECTIVE_DT)[1]', 'varchar(15)') ,13,0,':'),11,0,':'),9,0,' ')) EFFECTIVE_DT  
			,CONVERT(DATETIME,STUFF(STUFF(STUFF(X.n.value('(EXPIRATION_DT)[1]', 'varchar(15)') ,13,0,':'),11,0,':'),9,0,' ')) EXPIRATION_DT 
			,a.InsertedDate
			,GETDATE()
			,'Processed'
            FROM #DatatoLoad a
     CROSS APPLY a.data.nodes('/EDW_Feed/ObjectCovInfo') AS X(n)  

	 
	 

-----------------------------------------------------------RECORD COUNT VALIDATION---------------------------------------------------------

	   UPDATE T 
	       SET Recordcount=X.n.value('(RecordCount)[1]', 'varchar(250)') 
		   FROM #DatatoLoad t
	CROSS APPLY t.data.nodes('/EDW_Feed') AS X(n) 
				WHERE PICKUPDATE IS NULL  
				  AND FILEID IN (SELECT * FROM #FILEIDTOPROCESS)
				  AND TYPE = 'EDW Audit'

  	   UPDATE T 
	       SET BatchID=x.n.value('(BATCH_ID)[1]','varchar(250)')  
		   FROM #DatatoLoad t
	CROSS APPLY t.data.nodes('/EDW_Feed') AS X(n)

   
   ;WITH MATCHINGRECORDCOUNT AS (
		           SELECT 
				          COUNT(1) AUDIT_COUNT
						  ,FILE_ID 
						  FROM AW_SRC.VAULT.AUDIT_DATA 
						  WHERE FILE_ID IN (SELECT * FROM #FILEIDTOPROCESS)
						  GROUP BY FILE_ID
		                  )
		,CTE2 AS (
		           SELECT 
				         FILEID
				        ,RECORDCOUNT,AUDIT_COUNT 
				         FROM MATCHINGRECORDCOUNT A 
		      INNER JOIN #DATATOLOAD T  ON A.FILE_ID=T.FILEID AND RECORDCOUNT=AUDIT_COUNT
		  )
		  --SELECT * FROM CTE2
		  UPDATE MSG
		  SET   MSG.SUCCESSCOUNT=B.AUDIT_COUNT
			  ,[STATUS]='PROCESSED'
			  ,[PICKUPDATE]= GETDATE()
			  ,[PROCESSED]=1
		   FROM #DATATOLOAD MSG
			  INNER JOIN CTE2 B ON MSG.FILEID=B.FILEID


-----------------------------------------------UPDATING VAULT.MESSAGE TABLE FROM TEMP #DATATOLOAD---------------------------------------

			 UPDATE MSG 
			     SET MSG.Status='Processed'
					,MSG.PickupDate=GETDATE()
					,MSG.StatusMessage='Success'
			        ,MSG.Processed=1
					,Msg.BatchID=Temp.BatchID
					,Msg.RecordCount=Temp.RecordCount
					,Msg.SuccessCount=Temp.SuccessCount
					 from #DATATOLOAD Temp
			  INNER JOIN  AW_SRC.VAULT.MESSAGE  MSG
			  ON Temp.FileId=MSG.fileid



		
/*
-----------------------------------------------Inserting audit totals  into EDW_Staging.dbo.audit_result table ----------------------------------------------

 ;With AuditTotal AS(
						  Select 
						         SUM(ITDAMOUNT) ITDAMOUNT
								,Cov.ChargeType 
								From AW_SRC.Vault.Audit_Data Audit
						  INNER JOIN AW_SRC.Vault.LocCovLookup Cov
						          ON audit.coverage_id=Cov.covid
						      --WHERE FILEID in (SELECT * from 
						          Group by Cov.ChargeType
		   )
		  ,Audit_Result AS ( select 
		                            ITDAMount
								   ,'Vault Premium' AS Measure_name 
								   from AuditTotal
		                           where chargetype='Premium'

								   UNION ALL
							select 
								    ITDAMount
								   ,'Vault Commission' AS Measure_name 
								    from AuditTotal
								    where chargetype='Commission'

								   UNION ALL
							select 
							        ITDAMount
								   ,'Vault Brokerage' AS Measure_name 
								    from AuditTotal
								    where chargetype='Brokerage Fee'
								   )
		  


		--INSERT INTO EDW_Staging.dbo.audit_result
		--(
		--  measure_key
		-- ,audit_datetime
		-- ,edw_value
		-- ,src_value
		-- ,known_variance
		-- ,diff_between_edw_and_src
		-- ,is_current
		--)

		 select 
		         measure_key
				,GETDATE() audit_datetime
				,0.00 AS edw_value
				,ITDAMOUNT AS SRC_Value
				,0.00 AS known_variance
				,0.00 AS diff_between_edw_and_src
				,1 AS is_current
				,Measure.measure_name
				from Audit_result Audit
		  INNER JOIN EDW_Staging.dbo.Audit_Measure Measure
		          On Audit.Measure_name=Measure.Measure_name


				  select * from EDW_Staging.dbo.Audit_Measure


				  select * from AW_SRC.Vault.Audit_Data  a
				  Inner join AWE_SRC.Vault.Loccovlookup b
				  on 

				  where file_id=300
				  


;with cte as (
				    Select 
						         SUM(ITDAMOUNT) auditAmount
								,Cov.ChargeType 
								From AW_SRC.Vault.Audit_Data Audit
						  INNER JOIN AW_SRC.Vault.LocCovLookup Cov
						          ON audit.coverage_id=Cov.covid
								  where file_id=300
						   Group by Cov.ChargeType
						   )
					,cte2 as	(  

						   Select sum(CoverageCurrentTermAmount) coverageAmount ,ChargeType from AW_SRC.Vault.Coveragetrx
						   where fileid=300
						   Group by ChargeType
						   )
						   select 
						         cte.ChargeType
						        , auditAmount  as AuditFileAmount
								, coverageAmount As TransactionFileAmount
						   
						   from cte Left Outer join cte2 on cte.ChargeType=cte2.ChargeType


----------06112019----------------Delete 30 days older Audit Reords------Arshiya---------------------------------------------------------

 Delete from [Vault].[Audit_Data] WHERE [Load_Date] <= GETDATE()-30

---------------------------------------------------------------END--------------------------------------------------------------------------------
*/		
		
		SET @v_rows_processed = ROWCOUNT_BIG()
	SET @v_last_processed_audit_key = SCOPE_IDENTITY()
	SET @v_max_audit_key = ISNULL(@v_last_processed_audit_key,@v_max_audit_key)

	SET @v_process_end_datetime = CURRENT_TIMESTAMP

	EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
		@pn_rows_processed = @v_rows_processed,
		@pn_max_external_event_id = @v_max_external_event_id,
		@pdt_data_datetime = @v_data_datetime,
		@pdt_process_start_datetime = @v_process_start_datetime,
		@pdt_process_end_datetime = @v_process_end_datetime,
		@pn_error_number = @v_error, @ps_comment = NULL,
	@pn_max_processed_event_id = @v_max_audit_key, 
	@ps_parameter=''

		COMMIT TRANSACTION
	END TRY
	BEGIN CATCH
		IF @@TRANCOUNT > 0
		ROLLBACK TRANSACTION ;

		SET @v_process_end_datetime = CURRENT_TIMESTAMP
		SET @v_error = ERROR_NUMBER()
		SET @v_error_severity = ERROR_SEVERITY() ;
		SET @v_error_state = ERROR_STATE() ;

	SET @v_user_message = 'Error: Loading '  + @v_process_name
		+ ' data between event range '
		+ ISNULL(CAST(@v_from AS VARCHAR), 'NULL') + ' and '
		+ ISNULL(CAST(@v_to AS VARCHAR), 'NULL') + ' .'

	EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
		@pn_rows_processed = @v_rows_processed,
		@pdt_process_start_datetime = @v_process_start_datetime,
		@pdt_data_datetime = @v_data_datetime,
		@pdt_process_end_datetime = @v_process_end_datetime,
		@pn_error_number = @v_error, @ps_comment = @v_user_message,
		@pn_max_processed_event_id = @v_max_audit_key,
	@ps_parameter=''
		EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
			@user_message = @v_user_message, @status = 0,
			@remedy = 'Contact DB-DW'
		SET @v_user_message = @v_user_message + ERROR_MESSAGE() ;
		RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

	END CATCH

  




		  