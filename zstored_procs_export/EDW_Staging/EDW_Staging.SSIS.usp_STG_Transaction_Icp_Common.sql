-- Database: EDW_Staging
-- Schema: SSIS
-- Procedure: usp_STG_Transaction_Icp_Common

--SSIS.[usp_STG_Transaction_Icp_Common] 'procede'
CREATE PROCEDURE SSIS.[usp_STG_Transaction_Icp_Common] @vs_LoadType VARCHAR(10)
AS 

	/*****************************************************************************
	**		Name:	[SSIS].[usp_STG_Transaction_Icp_Common]
	**		Desc:	Updates ICP in TDS tables based on the load type
	**		Tables:  EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING  for non-Procede load
	**               EDW_Staging.Procede.TDS_CLAIM_PROCEDE_RI for Procede load
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		04/05/2013	Masha Shtaveman	Initial Version
	**		12/18/2013	Tom Quinn		Changed for DNA / Canada
	**		02/20/2015	Tom Quinn		AWAL Logic
			10/23/2015	Gray Eastaugh	Alter the AWAR special ICP logic to only impact AWAR policies and not 
			01/16/2018  Max Gluzman	    update US ICP logic to 0 for any transaction regardless of YOA 2018 or later
	******************************************************************************/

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

    BEGIN TRY 

        BEGIN TRANSACTION 
        
			/*Gather all of the special cases in the single temp table*/
			SELECT DISTINCT  PLCY_NBR,
			14.0000/34.0000 as ICP,
			'AWAR' AS TransactionInsurerCode
			INTO #AWAR_LOGIC
			FROM
			EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING TDS INNER JOIN
			EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON TDS.DIRECT_MASTER_POLICY=MP.BE_ID INNER JOIN
			EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER TI ON TDS.TRANSACTION_INSURER=TI.BE_ID
			WHERE LOB_CD IN ('C1A','ENERGY','ENER') AND CAST(INCEPT__1 AS DATETIME)  BETWEEN '10/01/2004' AND '05/31/2006' 
				AND TI.TRANSACTION_INSURER_CODE='AWAR'
			UNION
			SELECT DISTINCT  PLCY_NBR,
			21.5000/41.5000 as ICP,
			'AWAR' AS TransactionInsurerCode
			FROM
				EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING TDS INNER JOIN
				EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON TDS.DIRECT_MASTER_POLICY=MP.BE_ID INNER JOIN
				EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER TI ON TDS.TRANSACTION_INSURER=TI.BE_ID
			WHERE LOB_CD IN ('C1A','ENERGY','ENER') AND CAST(INCEPT__1 AS DATETIME)  BETWEEN '06/01/2006' AND '05/31/2007'
				AND TI.TRANSACTION_INSURER_CODE='AWAR'
			UNION
			SELECT DISTINCT PLCY_NBR,
			.80 as ICP,
			'AWAR' AS TransactionInsurerCode
			FROM
				EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING TDS INNER JOIN
				EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON TDS.DIRECT_MASTER_POLICY=MP.BE_ID INNER JOIN
				EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER TI ON TDS.TRANSACTION_INSURER=TI.BE_ID
			WHERE LOB_CD IN ('C1A','ENERGY','ENER') AND CAST(INCEPT__1 AS DATETIME)  BETWEEN '06/01/2007' AND '12/31/2007' 
				AND TI.TRANSACTION_INSURER_CODE='AWAR'
			UNION
			-- New addition as per Marshall for AWAR and incept dates between 10/1/2004 and 12/31/2007 (inclusive)
			-- ICP is based on % of premium ceded by policy so it can't be done at the transaction level as per above ICP derivation
			SELECT DISTINCT Final_ICP.PLCY_NBR,
				CASE 
					WHEN TRANSACTION_INSURER_CODE ='AWAE' THEN 0.85 
					WHEN TRANSACTION_INSURER_CODE='AWAC' THEN 1
					ELSE 
						Final_ICP.TransactionICP 
				END	as ICP,
				TRANSACTION_INSURER_CODE AS TransactionInsurerCode
			FROM
				EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING TDS INNER JOIN
				EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON TDS.DIRECT_MASTER_POLICY=MP.BE_ID INNER JOIN
				EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER MINS ON TDS.TRANSACTION_INSURER=MINS.TRANSACTION_INSURER INNER JOIN
							  (
									SELECT      
										  plcy_nbr,
										  incept__1,
										  PremUSD,
										  CededPremUSD,
										  ROUND(CASE 
												WHEN ABS(PremUSD +  CededPremUSD) <= 1 THEN 0
												ELSE CASE WHEN (0.8 * PremUSD + 1 * CededPremUSD)/ (PremUSD +  CededPremUSD) <0 THEN 0 ELSE (0.8 * PremUSD + 1 * CededPremUSD)/ (PremUSD +  CededPremUSD) END
										  END,2)      as TransactionICP
									FROM
									(
									SELECT
										  plcy_nbr,
										  incept__1,
										  SUM(CASE WHEN PRMFLG.PREM_FLG_NAME='Y' AND RIFLAG.GROSS_RI_NAME='Gross' THEN TDS.TRANSACTION_AMOUNT__USD_ ELSE 0 END)  as PremUSD,
										  SUM(CASE WHEN PRMFLG.PREM_FLG_NAME='Y' AND RIFLAG.GROSS_RI_NAME='RI' THEN TDS.TRANSACTION_AMOUNT__USD_ ELSE 0 END)  as CededPremUSD
									FROM
										  EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING TDS INNER JOIN
										  EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON TDS.DIRECT_MASTER_POLICY=MP.BE_ID INNER JOIN
										  EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER TI ON TDS.TRANSACTION_INSURER=TI.BE_ID INNER JOIN
										  EDW_PREPROD.dbo.MAP_GROSS_RI RIFLAG ON TDS.GROSS_RI=RIFLAG.BE_ID AND RIFLAG.END_DATE='12/31/9999' INNER JOIN
										  EDW_PREPROD.dbo.MAP_PREMIUM_FLAG PRMFLG ON TDS.PREMIUM_FLAG=PRMFLG.BE_ID AND PRMFLG.END_DATE='12/31/9999'
									WHERE
										  TI.TRANSACTION_INSURER_CODE='AWAR'
										  AND MP.INCEPT__1 BETWEEN '10/1/2004' and '12/31/2007'
									group by 
										  plcy_nbr,
										  MP.INCEPT__1
									) T1  
							  ) Final_ICP ON MP.PLCY_NBR=Final_ICP.PLCY_NBR
	  



			-- special cases at PolicyLevel
			select distinct PLCY_NBR,
				ICPValue as ICP
			INTO #TEMP_ICP
			FROM
				EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING TDS INNER JOIN
				EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON TDS.DIRECT_MASTER_POLICY collate database_default=MP.BE_ID INNER JOIN
				EDW_STAGING.dbo.STG_Policy_ICP_SpecialCases SC ON MP.PLCY_NBR collate database_default=SC.PolicyReferenceID                 
			UNION
			-- lex 2004
			SELECT DISTINCT plcy_nbr
			,0 as ICP
			FROM
				EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING TDS INNER JOIN
				EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON TDS.DIRECT_MASTER_POLICY=MP.BE_ID INNER JOIN
				EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER TI ON TDS.TRANSACTION_INSURER=TI.BE_ID
			WHERE PLCY_PROD_SECT_CD collate database_default IN (SELECT SectionCode FROM EDW_STAGING.dbo.stg_cbe_productgroup WHERE (SectionName like '%Lexington%') OR (ProductDepartmentName like '%Lexington%')) AND ASSMD_DIRECT_CD='A' AND (CAST(INCEPT__1 AS DATETIME) BETWEEN '07/01/2004' AND '12/31/2004')



	  
		    
			/*Procede TDS Table */
			/* Update ICP in the corresponding TDS tables based on the Process */
			IF RTRIM(@vs_LoadType) = 'PROCEDE'
			BEGIN
				
				
				-- Main Update first
				Update 
					EDW_Staging.Procede.TDS_CLAIM_PROCEDE_RI 
				Set 
					TransactionICP=   
				case when TRANSACTION_INS_CD = 'AWAU' then
					case 
					  when CONVERT(DATETIME,INCEPT__1) < '01/01/2008' then  0.85
					  when CONVERT(DATETIME,INCEPT__1) > '12/31/2007' then  0.7 
					  else 0
					end
				when TRANSACTION_INS_CD in ( 'NUIC' , 'AWNAC') then
                    case
                       when CONVERT(DATETIME,INCEPT__1) >= '12/31/2006' and  RISK_LOC_ST_CD = 'FL' then  0.50
                       when CONVERT(DATETIME,INCEPT__1) < '01/01/2008'  and  RISK_LOC_ST_CD <> 'FL' then  0.85 
                       when CONVERT(DATETIME,INCEPT__1) > '12/31/2007'  and  RISK_LOC_ST_CD <> 'FL' then  0.70 
                       else 0
                    end
                 when TRANSACTION_INS_CD = 'AWRE' then
                    case
                        when CONVERT(DATETIME,INCEPT__1) < '01/01/2008'  and  RISK_LOC_ST_CD <> 'FL' then  0.85 
                        when CONVERT(DATETIME,INCEPT__1) > '02/29/2008' and  RISK_LOC_ST_CD = 'FL'  then  0.50 
                        when CONVERT(DATETIME,INCEPT__1) > '02/29/2008' and  RISK_LOC_ST_CD <> 'FL'  then  0.70 
                        else 0
                    end
                  when TRANSACTION_INS_CD in ( 'CIC', 'CSIC', 'PRIC', 'GAIC') then
                     case
                         when CONVERT(DATETIME,INCEPT__1) < '10/20/2008' then  0 
                         when CONVERT(DATETIME,INCEPT__1) >= '10/20/2008' and  RISK_LOC_ST_CD = 'FL'  then  0.50 
                         when CONVERT(DATETIME,INCEPT__1) >= '10/20/2008' and  RISK_LOC_ST_CD <> 'FL'  then  0.70 
                         else 0
                     end
                  when TRANSACTION_INS_CD in ( 'DNA') then
					case when RISK_LOC_CTRY_CD = 'CANAD' then -- Canada Specific ICP
						case
							when CONVERT(DATETIME,INCEPT__1) < '01/01/2013' then  0.25 
							else 0.70
						end
					else
						case
							when CONVERT(DATETIME,INCEPT__1) < '10/20/2008' then  0 
							when CONVERT(DATETIME,INCEPT__1) >= '10/20/2008' and  RISK_LOC_ST_CD = 'FL'  then  0.50 
							when CONVERT(DATETIME,INCEPT__1) >= '10/20/2008' and  RISK_LOC_ST_CD <> 'FL'  then  0.70 
							else 0
						end
					end
                  when TRANSACTION_INS_CD in ( 'DSI') then
                     case
                          when CONVERT(DATETIME,INCEPT__1) < '10/20/2008' then  0 
                          when CONVERT(DATETIME,INCEPT__1) >= '10/20/2008' and  CONVERT(DATETIME,INCEPT__1) < '01/01/2010' then  0.63
                          when CONVERT(DATETIME,INCEPT__1) >= '01/01/2010' then  0.70 
                          else 0
                      end
                  when TRANSACTION_INS_CD in ( 'AWAR') then -- aw europe re
                      case
                          WHEN  CAST(INCEPT__1 AS DATETIME) BETWEEN '10/01/2004' AND '09/30/2005' THEN 35.0000/55.0000
                          WHEN  CAST(INCEPT__1 AS DATETIME)  BETWEEN '10/01/2005' AND '03/31/2006' THEN 45.0000/65.0000
                          WHEN  CAST(INCEPT__1 AS DATETIME)  BETWEEN '04/01/2006' AND '10/31/2006' THEN 35.0000/55.0000
                          WHEN  CAST(INCEPT__1 AS DATETIME)  < '10/01/2004' THEN 0.8500
                          WHEN  CAST(INCEPT__1 AS DATETIME)  BETWEEN '10/01/2004' AND '1/1/2008'  THEN 25.0000/45.0000
                          WHEN  CAST(INCEPT__1 AS DATETIME)  > '12/31/2007' THEN 0.85
                          else 0
                      end
                  when TRANSACTION_INS_CD in ( 'AWAE') then -- aw europe
                      case
                          when CAST(INCEPT__1 AS DATETIME)  < '1/1/2008' THEN 0.85
                          when CAST(INCEPT__1 AS DATETIME)  > '12/31/2007' THEN 0.85  
                          else 0  
                      END
                  when TRANSACTION_INS_CD in ( 'AWSP') then -- singapore
                      case 
                          when CAST(INCEPT__1 AS DATETIME)  > '12/31/2007' THEN 0.85
                          else 0
                       end
                  WHEN TRANSACTION_INS_CD IN ('AWSW') THEN 0 -- switzerland
                  WHEN TRANSACTION_INS_CD IN ('AWLB') THEN 0 -- labuan
                  WHEN TRANSACTION_INS_CD IN ('AWAS','AWLL','AWAL') THEN 0 -- hk
                  WHEN TRANSACTION_INS_CD IN ('AWAC','AWTC') THEN 1.0 -- bda, bda trade credit
                  ELSE 0
                  END,
                  
                  TransactionICPFLAG=
                      CASE
                         WHEN CAST(INCEPT__1 AS DATETIME)>'12/31/2007' THEN 'Gross'
                         ELSE 'Net'
                      END 
                      
                  FROM
                  EDW_Staging.Procede.TDS_CLAIM_PROCEDE_RI TDS INNER JOIN
                  EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON TDS.DIRECT_MASTER_POLICY=MP.BE_ID  Collate SQL_Latin1_General_CP1_CI_AS
				
				
	

				/*Update AWAR special cases in the procede TDS table*/
				UPDATE  
					EDW_Staging.Procede.TDS_CLAIM_PROCEDE_RI
				SET 
					[TRANSACTIONICP] = ICP
				FROM
				EDW_Staging.Procede.TDS_CLAIM_PROCEDE_RI TDS 
				INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON TDS.DIRECT_MASTER_POLICY=MP.BE_ID  Collate SQL_Latin1_General_CP1_CI_AS
				INNER JOIN #AWAR_LOGIC TEMP on TEMP.PLCY_NBR = MP.PLCY_NBR  Collate SQL_Latin1_General_CP1_CI_AS 
				WHERE TEMP.TransactionInsurerCode='AWAR' AND MP.INSRD_CD='AWAR'

				/*Update special cases in the procede TDS table*/
				UPDATE  
					EDW_Staging.Procede.TDS_CLAIM_PROCEDE_RI
				SET 
					[TRANSACTIONICP] = ICP
				FROM
				EDW_Staging.Procede.TDS_CLAIM_PROCEDE_RI TDS 
				INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON TDS.DIRECT_MASTER_POLICY=MP.BE_ID  Collate SQL_Latin1_General_CP1_CI_AS
				INNER JOIN #TEMP_ICP TEMP on TEMP.PLCY_NBR = MP.PLCY_NBR  Collate SQL_Latin1_General_CP1_CI_AS

			
			END /*End Procede Updates*/
			
			
			/*Non-Procede TDS tables*/ 
			ELSE 
			BEGIN
				/*Main Update*/
				UPDATE 
					tds
				SET TransactionICP = CASE
							WHEN (
								Transaction_Insurer_Code IN (
								'AWAU',
								'AWRE',
								'DNA',
								'DSI',
								'CIC', 'CSIC', 'PRIC', 'GAIC', 'AWSIC','AWSLIC' ,
								'NUIC'
								) AND CLM.CLM_SECT is null and mt.K1PERIOD_OF_TIME >='1/1/2018'
							) THEN 0
				when Transaction_Insurer_Code = 'AWAU' then
					case 
						when CONVERT(DATETIME,INCEPT__1) < '01/01/2008' then  0.85
						when CONVERT(DATETIME,INCEPT__1) > '12/31/2007' then  0.7 
						else 0
					end
				when Transaction_Insurer_Code in ( 'NUIC' , 'AWNAC') then
					case
						when CONVERT(DATETIME,INCEPT__1) >= '12/31/2006' and  RISK_LOC_ST_CD = 'FL' then  0.50
						when CONVERT(DATETIME,INCEPT__1) < '01/01/2008'  and  RISK_LOC_ST_CD <> 'FL' then  0.85 
						when CONVERT(DATETIME,INCEPT__1) > '12/31/2007'  and  RISK_LOC_ST_CD <> 'FL' then  0.70 
						else 0
					end
				when Transaction_Insurer_Code = 'AWRE' then
					case
						when CONVERT(DATETIME,INCEPT__1) < '01/01/2008'  and  RISK_LOC_ST_CD <> 'FL' then  0.85 
						when CONVERT(DATETIME,INCEPT__1) > '02/29/2008' and  RISK_LOC_ST_CD = 'FL'  then  0.50 
						when CONVERT(DATETIME,INCEPT__1) > '02/29/2008' and  RISK_LOC_ST_CD <> 'FL'  then  0.70 
						else 0
					end
				when Transaction_Insurer_Code in ( 'DNA', 'CIC', 'CSIC', 'PRIC', 'GAIC') then
					case
						when CONVERT(DATETIME,INCEPT__1) < '10/20/2008' then  0 
						when CONVERT(DATETIME,INCEPT__1) >= '10/20/2008' and  RISK_LOC_ST_CD = 'FL'  then  0.50 
						when CONVERT(DATETIME,INCEPT__1) >= '10/20/2008' and  RISK_LOC_ST_CD <> 'FL'  then  0.70 
						else 0
					end
				when Transaction_Insurer_Code in ( 'DSI') then
					case
						when CONVERT(DATETIME,INCEPT__1) < '10/20/2008' then  0 
						when CONVERT(DATETIME,INCEPT__1) >= '10/20/2008' and  CONVERT(DATETIME,INCEPT__1) < '01/01/2010' then  0.63
						when CONVERT(DATETIME,INCEPT__1) >= '01/01/2010' then  0.70 
						else 0
					end
				when Transaction_Insurer_Code in ( 'AWAR') then -- aw europe re
					case
						WHEN  CAST(INCEPT__1 AS DATETIME) BETWEEN '10/01/2004' AND '09/30/2005' THEN 35.0000/55.0000
						WHEN  CAST(INCEPT__1 AS DATETIME)  BETWEEN '10/01/2005' AND '03/31/2006' THEN 45.0000/65.0000
						WHEN  CAST(INCEPT__1 AS DATETIME)  BETWEEN '04/01/2006' AND '10/31/2006' THEN 35.0000/55.0000
						WHEN  CAST(INCEPT__1 AS DATETIME)  < '10/01/2004' THEN 0.8500
						WHEN  CAST(INCEPT__1 AS DATETIME)  BETWEEN '10/01/2004' AND '1/1/2008'  THEN 25.0000/45.0000
						WHEN  CAST(INCEPT__1 AS DATETIME)  > '12/31/2007' THEN 0.85
						else 0
					end
				when Transaction_Insurer_Code in ( 'AWAE') then	 -- aw europe
					case
						when CAST(INCEPT__1 AS DATETIME)  < '1/1/2008' THEN 0.85
						when CAST(INCEPT__1 AS DATETIME)  > '12/31/2007' THEN 0.85	
						else 0  
					END
				when Transaction_Insurer_Code in ( 'AWSP') then	-- singapore
					case 
						when CAST(INCEPT__1 AS DATETIME)  > '12/31/2007' THEN 0.85
						else 0
					end
				WHEN Transaction_Insurer_Code IN ('AWSW') THEN 0 -- switzerland
				WHEN Transaction_Insurer_Code IN ('AWLB') THEN 0 -- labuan
				WHEN Transaction_Insurer_Code IN ('AWAS','AWLL','AWAL') THEN 0 -- hk
				WHEN Transaction_Insurer_Code IN ('AWAC','AWTC') THEN 1.0 -- bda, bda trade credit
				else 0
				end,
					transactionICPFLAG=
						CASE
						   WHEN CAST(INCEPT__1 AS DATETIME)>'12/31/2007' THEN 'Gross'
						   ELSE 'Net'
						END 
				FROM
					EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING TDS INNER JOIN
					EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON TDS.DIRECT_MASTER_POLICY=MP.BE_ID INNER JOIN
					EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER TI ON TDS.TRANSACTION_INSURER=TI.BE_ID LEFT JOIN
					EDW_PREPROD.dbo.MAP_CLM CLM ON TDS.CLAIM_SECTION = CLM.CLM_SECT and CLM.end_date = '12/31/9999' LEFT JOIN
					EDW_PREPROD.dbo.MAP_TIME MT ON TDS.REPORTING_DAY=MT.BE_ID


				

				/*Update special cases in the TDS_DIRECT_UNDERWRITING*/
				UPDATE
					EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING
				SET
					TransactionICP= ICP
				FROM EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING TDS 
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON TDS.DIRECT_MASTER_POLICY=MP.BE_ID 
					INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER MINS ON TDS.TRANSACTION_INSURER=MINS.TRANSACTION_INSURER AND MINS.END_DATE='9999-12-31'
					INNER JOIN #AWAR_LOGIC TEMP on TEMP.PLCY_NBR = MP.PLCY_NBR  Collate SQL_Latin1_General_CP1_CI_AS  AND TEMP.TransactionInsurerCode=MINS.TRANSACTION_INSURER_CODE

				/*Update special cases in the TDS_DIRECT_UNDERWRITING*/
				UPDATE
					EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING
				SET
					TransactionICP= ICP
				FROM EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING TDS 
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON TDS.DIRECT_MASTER_POLICY=MP.BE_ID  
					INNER JOIN #TEMP_ICP TEMP on TEMP.PLCY_NBR = MP.PLCY_NBR  
								


			END /*Non-Procede Updates*/
			
			
			DROP TABLE #TEMP_ICP
							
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

