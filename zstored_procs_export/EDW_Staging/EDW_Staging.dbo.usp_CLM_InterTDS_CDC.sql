-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_CLM_InterTDS_CDC


CREATE PROCEDURE [dbo].[usp_CLM_InterTDS_CDC]
AS
 

  /*****************************************************************************
            **   Name:  [dbo].[usp_CLM_InterTDS_CDC]
            **   Desc:     updates table
            **   Tables:   EDW_Staging.[dbo].[STG_CLM_TDS_TransactionBase]
            **               
            **
            **    Date:				Author:             Description:
            **    ----------		------------        ---------------------------------------
            **    9Jan2012			Suzanne Hirbour       Conversion from legacy .sql file
            **		5/11/12			rmm					change from table var to temp table & added indexes
			**	   10-Sep-2014		tq					Added reserve authoriser logic
			**	   20-Feb-2015		tq					Added logic for AWAL
            **	   2020-02-19		Colin Daley			EDW-4245: Add logic to not load un-authorized payments / reserve movements
			**		2020-06-03		Gray Eastaugh		EDW-5266 Add logic to include current and future partition period for staging claim transactions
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

 IF NOT EXISTS (
                  SELECT etl_controller_key 
                  FROM   ETL.dbo.etl_controller
                  WHERE   process_name = @vs_process_name
                  )
                  
BEGIN
              
        SET @vs_user_message = 'Error: Initial logging failed '
            + @vs_process_name  + '.  Process was halted.'
                            
            /*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

            /*Raise error to SQL Agent*/
        
            
            SET @vn_error_severity = 1;
            SET @vn_error_state = 10 ;
			RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )
END

ELSE
      
BEGIN


			BEGIN TRY 

					BEGIN TRANSACTION 
                                
DECLARE @PartitionDate SMALLDATETIME
SELECT @PartitionDate=current_partition_date from EDW_PREPROD.dbo.partition_manager
                                            

CREATE TABLE #MAP_POLICY_DIRECT (
	[ASSMD_DIRECT_CD] [varchar](30)COLLATE SQL_Latin1_General_CP1_CI_AS,
	[RISK_LOC_ST_CD] [varchar](30) COLLATE SQL_Latin1_General_CP1_CI_AS,	
	[LOB_CD] [varchar](30) COLLATE SQL_Latin1_General_CP1_CI_AS,	
	[INSRD_CD] [varchar](30) COLLATE SQL_Latin1_General_CP1_CI_AS,	
	[INCEPT__1] [datetime] ,	
	[PLCY_SECT_CD] [varchar](30) COLLATE SQL_Latin1_General_CP1_CI_AS,	
	[PLCY_PROD_SECT_CD] [varchar](30)COLLATE SQL_Latin1_General_CP1_CI_AS,
	[MAPPOL_PK_ID] [int] IDENTITY (1,1) Primary Key)


TRUNCATE TABLE EDW_Staging.[dbo].[STG_CLM_TDS_TransactionBase]


INSERT INTO [EDW_Staging].[dbo].[STG_CLM_TDS_TransactionBase]
           ([ClaimsMasterCode]
           ,[ClaimsSectionCode]
           ,[ClaimsTrnHdrCode]
           ,[ClaimsAmtCode]
           ,[DirectMasterCode]
           ,[DirectMasterSeq]
           ,[DirectSectionSeq]
           ,[Layer_CD]
           ,[DirectSectionDetSeq]
           ,[DirectCovSeq]
           ,[RIMasterCode]
           ,[RIMasterSeq]
           ,[RISectionSeq]
           ,[RIAttachSeq]
           ,[StatsHdrSeq]
           ,[StatsSecSeq]
           ,[PaymentDate]
           ,[EntryDate]
           ,[ClaimsDatePaidFrom]
           ,[ClaimsDatePaidTo]
           ,[PostingDate]
           ,[ReportingDate]
           ,[TransDate]
           ,[OrigCurrency]
           ,[TransAmtUSD]
           ,[MvmtAmtUSD]
           ,[TransAmtOrig]
           ,[MvmtAmtOrig]
           ,[OutstandingPayment]
           ,[OutstandingType]
           ,[FGUAmount]
           ,[MvmtType2]
           ,[AuthStatus]
           ,[OSStatus]
           ,[Payee]
           ,[ClaimUserCode]
           ,[AmountRetainedFlag]
           ,[SectionCode]
           ,[SectionDetailCode]
           ,[CoverageCode]
           ,[PaymentAuthorizer]
           ,[AuthorisedDate]
           ,[AuthorisedTime]
           ,[ClaimTransactionASLOB]
           ,[ClaimTransactionFXRate]
           ,[ICP]
           ,[ICPFlag])
SELECT DISTINCT ZKG0.G0FANO --AS ClaimsMasterCode ,
				, ZKG0.G0FBCD --AS ClaimsSectionCode ,
				, ZKG0.G0F3CD --AS ClaimsTrnHdrCode ,
				, ISNULL(ZKG3.G3F8CD, '0')-- AS ClaimsAmtCode ,
				, ZKG0.G0MANU --AS DirectMasterCode ,
				, ZKG0.G0MASE --AS DirectMasterSeq ,
				, ZKG0.G0RKRS --AS DirectSectionSeq ,
				, ZKFB.FBK91C --AS Layer_CD ,
				, ZKFB.FBFBSD --AS DirectSectionDetSeq ,
				, ZKFB.FBFBCV --AS DirectCovSeq ,
				, ZKG0.G0F3MN --AS RIMasterCode ,
				, ZKG0.G0F3MS --AS RIMasterSeq ,
				, ZKG0.G0F3SS --AS RISectionSeq ,
				, ZKG0.G0G0RI --AS RIAttachSeq ,
				, ZKG0.G0E0CD --AS StatsHdrSeq ,
				, ZKG0.G0E2CD --AS StatsSecSeq ,
-- payment date
				, CASE WHEN ZKG0.G0G0PD = '0' 
						THEN '01/01/1900'
						ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0G0PD), 2, 6))), 4), 2) + '/'
								+ RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0G0PD), 2, 6))), 2) + '/20'
								+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0G0PD),  2, 6))), 2)
						END --AS PaymentDate  
-- entry date
-- EDW-4245: Change Entry Date, originally mapped to the Claims Txn Header table (ZKG0.G0DJD1), to equal Authorised Date 
-- so txns from previous periods which are authorised in the current period will be be picked up by Procede
				,CASE WHEN ZKG3.G3G3PO = '0' 
				THEN 
				CASE WHEN lgc.LGDTDT IS NULL 
				THEN '01/01/1900'
				else

				LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), lgc.LGDTDT), 2, 6))), 4), 2) + '/'
								+ RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), lgc.LGDTDT), 2, 6))), 2) + '/20'
								+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), lgc.LGDTDT), 2, 6))), 2)
				END 
				ELSE
				CASE WHEN ZKT7.T7DJD1 IS NULL 
						THEN '01/01/1900'
						ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKT7.T7DJD1), 2, 6))), 4), 2) + '/'
								+ RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKT7.T7DJD1), 2, 6))), 2) + '/20'
								+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKT7.T7DJD1), 2, 6))), 2)
						END END 
--ClaimsDatePaidFrom
				, CASE WHEN ZKG0.G0G0FD = '0' 
						THEN '01/01/1900'
						ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0G0FD),2, 6))), 4), 2) + '/'                                                   
							 + RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0G0FD),2, 6))), 2) + '/20'                                                
							 + LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0G0FD),2, 6))), 2)
                                               
						END --AS ClaimsDatePaidFrom  
--ClaimsDatePaidTo
				, CASE WHEN ZKG0.G0G0DT = '0' 
						THEN '01/01/1900'
						ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0G0DT),2, 6))), 4), 2) + '/'                 
							+ RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0G0DT), 2, 6))), 2) + '/20'                                              
							+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0G0DT), 2, 6))), 2)
                                              
						END --AS ClaimsDatePaidTo  
--PostingDate
				,  CASE WHEN ZKG0.G0F3PD = '0' 
						THEN '01/01/1900'
						ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3PD),2, 6))), 4), 2) + '/'                                                   
							+ RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3PD),2, 6))), 2) + '/20'                                                
							+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3PD), 2, 6))), 2)
                                              
						END --AS PostingDate
--ReportingDate
				,  CASE WHEN ZKG0.G0F3RP = '0' 
						THEN '01/01/1900'
						ELSE RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3RP), 2, 6))), 2) + '/' + '01' + '/20'
							+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3RP), 2, 6))), 2)
						END --AS ReportingDate 
--Transdate
				, CASE WHEN ZKG0.G0F3TD = '0' 
						THEN '01/01/1900'
						ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3TD),  2, 6))), 4), 2) + '/'
							+ RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3TD),  2, 6))), 2) + '/20'
							+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3TD),  2, 6))), 2)
						END --AS TransDate 
				, ZKG0.G0F3OC --AS OrigCurrency ,
				, ISNULL(ZKG3.G3F8TB, '0') --AS TransAmtUSD ,
				, ISNULL(ZKG3.G3F8MB, '0') --AS MvmtAmtUSD ,
				, ISNULL(ZKG3.G3F8TO, '0') --AS TransAmtOrig ,
				, ISNULL(ZKG3.G3F8MO, '0') --AS MvmtAmtOrig ,
				, ISNULL(ZKG3.G3G3PO, '0') --AS OutstandingPayment ,
				, ISNULL(ZKG3.G3GGOT, '') --AS OutstandingType ,
				, ISNULL(ZKG3.G3G3P2, '') --AS FGUAmount ,
				, ISNULL(ZKG3.G3G3M2, '')-- AS MvmtType2 ,
				, ZKG0.G0CTHA --AS AuthStatus ,
				, ZKG0.G0G0P2 --AS OSStatus ,
				, edw_staging.dbo.IsNullOrBlank(ZKG0.G0G0PY, '-9999') --AS Payee ,
				, ZKG0.G0T8ID --AS ClaimUserCode ,
				, ISNULL(ZKG3.G3E3F1, '0') --AS AmountRetainedFlag ,
				, CASE WHEN ZKFB.FBK91C <> '*BK'
						THEN RTRIM(CONVERT(VARCHAR(14), ZKG0.G0MANU + ZKG0.G0MASE + ZKG0.G0RKRS + ZKFB.FBK91C))
						ELSE RTRIM(CONVERT(VARCHAR(11), ZKG0.G0MANU + ZKG0.G0MASE + ZKG0.G0RKRS))
						END --AS SectionCode 
				,  CASE WHEN ZKFB.FBK91C <> '*BK'
						THEN RTRIM(CONVERT(VARCHAR(17), ZKG0.G0MANU + ZKG0.G0MASE + ZKG0.G0RKRS + ZKFB.FBK91C + ZKFB.FBFBSD))
						ELSE RTRIM(CONVERT(VARCHAR(14), ZKG0.G0MANU + ZKG0.G0MASE + ZKG0.G0RKRS + ZKFB.FBFBSD))
						END --AS SectionDetailCode ,
				, CASE WHEN ZKFB.FBK91C <> '*BK'
						THEN RTRIM(CONVERT(VARCHAR(20), ZKG0.G0MANU + ZKG0.G0MASE + ZKG0.G0RKRS + ZKFB.FBK91C + ZKFB.FBFBSD + ZKFB.FBFBCV))
						ELSE RTRIM(CONVERT(VARCHAR(17), ZKG0.G0MANU + ZKG0.G0MASE + ZKG0.G0RKRS + ZKFB.FBFBSD + ZKFB.FBFBCV))
						END --AS CoverageCode ,
								----------------------
				, CASE WHEN ZKG3.G3G3PO = '0' THEN 
				CASE WHEN LTRIM(RTRIM(ISNULL(lgc.LGCUSR, '-9999'))) = '' THEN '-9999' ELSE ISNULL(lgc.LGCUSR, '-9999') end
				ELSE ISNULL(ZKT7.T7T8ID, '-9999') END AS PaymentAuthorizer 
				----------------------
				, CASE WHEN ZKG3.G3G3PO = '0' 
				THEN 
				CASE WHEN LGDTDT IS NULL 
				THEN '01/01/1900'
				else

				LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), LGDTDT), 2, 6))), 4), 2) + '/'
								+ RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), LGDTDT), 2, 6))), 2) + '/20'
								+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), LGDTDT), 2, 6))), 2)
				END 
				ELSE
				CASE WHEN T7DJD1 IS NULL 
						THEN '01/01/1900'
						ELSE LEFT(RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), T7DJD1), 2, 6))), 4), 2) + '/'
								+ RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), T7DJD1), 2, 6))), 2) + '/20'
								+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), T7DJD1), 2, 6))), 2)
						END END 
						AS AuthorisedDate 
				, CASE WHEN ZKG3.G3G3PO = '0' 
				THEN 

				( 
				CASE WHEN lglgtm IS NULL 
						THEN '00:00:00'
				ELSE 
				LEFT(REPLICATE('0', 6 - LEN(LTRIM(RTRIM(lglgtm)))) + CONVERT(VARCHAR(6), lglgtm), 2) + ':'
								+ RIGHT(LEFT(REPLICATE('0', 6 - LEN(LTRIM(RTRIM(lglgtm))))+ CONVERT(VARCHAR(6), lglgtm), 4), 2) + ':'
								+ RIGHT(REPLICATE('0', 6 - LEN(LTRIM(RTRIM(lglgtm)))) + CONVERT(VARCHAR(6), lglgtm), 2) END )
				 else
				CASE WHEN T7ETIM IS NULL 
						THEN '00:00:00'
						ELSE ( LEFT(REPLICATE('0', 6 - LEN(LTRIM(RTRIM(T7ETIM)))) + CONVERT(VARCHAR(6), T7ETIM), 2) + ':'
								+ RIGHT(LEFT(REPLICATE('0', 6 - LEN(LTRIM(RTRIM(T7ETIM))))+ CONVERT(VARCHAR(6), T7ETIM), 4), 2) + ':'
								+ RIGHT(REPLICATE('0', 6 - LEN(LTRIM(RTRIM(T7ETIM)))) + CONVERT(VARCHAR(6), T7ETIM), 2) )
						END 
						END AS AuthorisedTime 
				------------------
				, ISNULL(ASLOB.ASLOB, '0') --AS ClaimTransactionASLOB ,
				, CAST(G0F3OA AS DECIMAL(15, 8)) --AS ClaimTransactionFXRate ,
				, CAST(0 AS DECIMAL(18, 8)) --AS ICP ,
				, CAST('Uncoded' AS VARCHAR(20)) --AS ICPFlag

FROM    EDW_Staging.dbo.MAP_CLM_TRX_ASLOB ASLOB
			RIGHT OUTER JOIN src_genius_db.dbo.ZKG3DF00_ClaimTransAmount ZKG3 
				ON ASLOB.ClaimMasterCode = ZKG3.G3FANO
                   AND ASLOB.ClaimSectionCode = ZKG3.G3FBCD
                   AND ASLOB.ClaimTransHdrCode = ZKG3.G3F3CD
                   AND ASLOB.ClaimTransAmtCode = ZKG3.G3F8CD
			LEFT OUTER JOIN src_genius_db.dbo.ZKT7DF00_ClaimAuthEntries ZKT7
			INNER JOIN src_genius_db.dbo.ZKT8DF00_User ZKT8 
				ON ZKT7.T7T8ID = ZKT8.T8T8ID 
				ON ZKG3.G3FANO = ZKT7.T7FANO
                  AND ZKG3.G3FBCD = ZKT7.T7FBCD
                  AND ZKG3.G3F3CD = ZKT7.T7F3CD
			RIGHT OUTER JOIN src_genius_db.dbo.ZKG0DF00_ClaimTransHeader ZKG0 
				ON ZKG3.G3FANO = ZKG0.G0FANO
                   AND ZKG3.G3FBCD = ZKG0.G0FBCD
                   AND ZKG3.G3F3CD = ZKG0.G0F3CD
			LEFT OUTER JOIN src_genius_db.dbo.ZKFBDF00_ClaimSection ZKFB 
				ON ZKG0.G0FANO = ZKFB.FBFANO
                   AND ZKG0.G0FBCD = ZKFB.FBFBCD
            -- tq include to remove Nordeuropa
            LEFT OUTER JOIN src_genius_db.dbo.ZKFADF00_ClaimMaster ZKFA 
				ON ZKFB.FBFANO = ZKFA.FAFANO
		---- reserve auth joins
				left outer join SRC_GENIUS_DB.dbo.ZKLGDF00 lgc
				on LGFANO = G0FANO and LGFBCD = G0FBCD and LGF3CD = G0F3CD

				left outer join SRC_GENIUS_DB.dbo.ZASRDF00_User reserveAuth_user
				on reserveAuth_user.SRUSER = lgc.LGCUSR
				-------------
WHERE   ZKG0.G0FANO IN ( 
						SELECT FAFANO
                        FROM   EDW_Staging.dbo.MAP_Claims_CDC  )
                        -- EXCLUDE NORDEUROPA tq 2012-05-04
AND 	(FAFAMR not like '200%' and LEN(FAFAMR) <> 7)

--  2020-02-19  Colin Daley		EDW-4245: Add logic to not load un-authorized payments / reserve movements
AND ((ZKG0.G0CTHA ='1' AND ZKG3.G3G3PO =1)-- AUTH_STS authorised payments
OR (ZKG0.G0G0P2 ='1' AND ZKG3.G3G3PO =0)) -- OS_STS authorised reserves  

-- Ensure reporting period is this month
AND 			CAST(CASE WHEN ZKG0.G0F3RP = '0' 
				THEN '01/01/1900'
				ELSE RIGHT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3RP), 2, 6))), 2) + '/' + '01' + '/20'
				+ LEFT(RTRIM(LTRIM(SUBSTRING(CONVERT(VARCHAR(9), ZKG0.G0F3RP), 2, 6))), 2)
				END AS SMALLDATETIME) >=		@PartitionDate                        
                        

UPDATE  EDW_STAGING.dbo.STG_CLM_TDS_TransactionBase
SET     ICP = CASE WHEN INSRD_CD IN ( 'NUIC', 'AWRE' )
                        AND CAST(INCEPT__1 AS DATETIME) > '12/31/2006'
                        AND RISK_LOC_ST_CD = 'FL' 
                   THEN 0.50
                   WHEN INSRD_CD IN ( 'AWAU', 'NUIC', 'AWACUS', 'AWRE' )
                        AND PLCY_PROD_SECT_CD COLLATE database_default IN (
                        SELECT  SectionCode
                        FROM    EDW_STAGING.dbo.stg_cbe_productgroup
                        WHERE   ( SectionName LIKE '%Lexington%' )
                                OR ( ProductDepartmentName LIKE '%Lexington%' ) )
                        AND ASSMD_DIRECT_CD = 'A'
                        AND ( CAST(INCEPT__1 AS DATETIME) BETWEEN '07/01/2004'
                                                          AND '12/31/2004' )
                   THEN 0
                   WHEN INSRD_CD IN ( 'AWAR' )
                        AND LOB_CD IN ( 'C1A', 'ENERGY', 'ENER' )
                        AND CAST(INCEPT__1 AS DATETIME) BETWEEN '10/01/2004'
                                                        AND   '05/31/2006'
                   THEN 14.0000 / 34.0000
                   WHEN INSRD_CD IN ( 'AWAR' )
                        AND LOB_CD IN ( 'C1A', 'ENERGY', 'ENER' )
                        AND CAST(INCEPT__1 AS DATETIME) BETWEEN '06/01/2006'
                                                        AND   '05/31/2007'
                   THEN 21.5000 / 41.5000
                   WHEN INSRD_CD IN ( 'AWAR' )
                        AND LOB_CD IN ( 'C1A', 'ENERGY', 'ENER' )
                        AND CAST(INCEPT__1 AS DATETIME) BETWEEN '06/01/2007'
                                                        AND   '12/31/2007'
                   THEN .80
                   WHEN INSRD_CD IN ( 'AWAR' )
                        AND CAST(INCEPT__1 AS DATETIME) BETWEEN '10/01/2004'
                                                        AND   '09/30/2005'
                   THEN 35.0000 / 55.0000
                   WHEN INSRD_CD IN ( 'AWAR' )
                        AND CAST(INCEPT__1 AS DATETIME) BETWEEN '10/01/2005'
                                                        AND   '03/31/2006'
                   THEN 45.0000 / 65.0000
                   WHEN INSRD_CD IN ( 'AWAR' )
                        AND CAST(INCEPT__1 AS DATETIME) BETWEEN '04/01/2006'
                                                        AND   '10/31/2006'
                   THEN 35.0000 / 55.0000
                   WHEN INSRD_CD IN ( 'AWAR' )
                        AND CAST(INCEPT__1 AS DATETIME) < '10/01/2004'
                   THEN 0.8500
                   WHEN INSRD_CD IN ( 'AWAR' )
                        AND CAST(INCEPT__1 AS DATETIME) BETWEEN '10/01/2004'
                                                        AND   '1/1/2008'
                   THEN 25.0000 / 45.0000
                   WHEN INSRD_CD IN ( 'AWAU', 'NUIC', 'AWACUS', 'AWAE', 'AWRE' )
                        AND CAST(INCEPT__1 AS DATETIME) < '1/1/2008' 
                   THEN 0.85
                   WHEN INSRD_CD IN ( 'AWAS','AWLB', 'AWSW','AWLL','AWAL' ) 
                   THEN 0
                   WHEN INSRD_CD IN ( 'AWAE', 'AWAR', 'AWSP' )
                        AND CAST(INCEPT__1 AS DATETIME) > '12/31/2007'
                   THEN 0.85
                   WHEN INSRD_CD IN ( 'AWAU', 'NUIC', 'AWACUS', 'AWRE' )
                        AND CAST(INCEPT__1 AS DATETIME) > '12/31/2007'
                   THEN 0.70
                   WHEN INSRD_CD = 'AWAC' 
                   THEN 1.0
					END 
       , ICPFLAG = CASE WHEN CAST(INCEPT__1 AS DATETIME) > '12/31/2007'
                    THEN 'Gross'
                    ELSE 'Net'
					END COLLATE database_default
FROM    EDW_STAGING.dbo.STG_CLM_TDS_TransactionBase STG_CLM_TDS_TransactionBase
        LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_SECT_DET SD 
			ON STG_CLM_TDS_TransactionBase.SectionDetailCode COLLATE database_default = SD.PLCY_SECT_DET_CD
        INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP 
			ON MP.PLCY_SECT_DET = SD.BE_ID
                AND SD.END_DATE = '12/31/9999'

UPDATE  EDW_STAGING.dbo.STG_CLM_TDS_TransactionBase
SET     ICP = ICPValue
FROM    EDW_STAGING.dbo.STG_CLM_TDS_TransactionBase STG_CLM_TDS_TransactionBase
			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_SECT_DET SD 
				ON STG_CLM_TDS_TransactionBase.SectionDetailCode COLLATE database_default = SD.PLCY_SECT_DET_CD
			INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP 
				ON MP.PLCY_SECT_DET = SD.BE_ID
                    AND SD.END_DATE = '12/31/9999'
			INNER JOIN EDW_STAGING.dbo.STG_Policy_ICP_SpecialCases SC 
				ON MP.PLCY_NBR COLLATE database_default = SC.PolicyReferenceID

UPDATE  EDW_STAGING.dbo.STG_CLM_TDS_TransactionBase
SET     ICP = 1
FROM    EDW_STAGING.dbo.STG_CLM_TDS_TransactionBase STG_CLM_TDS_TransactionBase
			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_SECT_DET SD 
				ON STG_CLM_TDS_TransactionBase.SectionDetailCode COLLATE database_default = SD.PLCY_SECT_DET_CD
			INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP 
				ON MP.PLCY_SECT_DET = SD.BE_ID
                    AND SD.END_DATE = '12/31/9999'
WHERE   INSRD_CD = 'AWAC'


	
	Insert into #MAP_POLICY_DIRECT ([ASSMD_DIRECT_CD],[RISK_LOC_ST_CD],[LOB_CD],[INSRD_CD],[INCEPT__1],[PLCY_SECT_CD],[PLCY_PROD_SECT_CD])
	Select distinct[ASSMD_DIRECT_CD] 
			,[RISK_LOC_ST_CD] 	
			,[LOB_CD] 	
			,[INSRD_CD] 	
			,[INCEPT__1]	
			,[PLCY_SECT_CD]
			,[PLCY_PROD_SECT_CD]
	FROM    EDW_STAGING.dbo.STG_CLM_TDS_TransactionBase STG_CLM_TDS_TransactionBase
        LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP 
			ON STG_CLM_TDS_TransactionBase.SectionCode COLLATE database_default = MP.PLCY_SECT_CD
WHERE   ICPFlag = 'Uncoded'



UPDATE  EDW_STAGING.dbo.STG_CLM_TDS_TransactionBase
SET     ICP = CASE WHEN INSRD_CD = 'NUIC'
                        AND CAST(INCEPT__1 AS DATETIME) > '12/31/2006'
                        AND RISK_LOC_ST_CD = 'FL' 
                   THEN 0.50
                   WHEN INSRD_CD IN ( 'AWAU', 'NUIC', 'AWACUS' )
                        AND PLCY_PROD_SECT_CD  IN (
                        SELECT  SectionCode
                        FROM    EDW_STAGING.dbo.stg_cbe_productgroup
                        WHERE   ( SectionName LIKE '%Lexington%' )
                                OR ( ProductDepartmentName LIKE '%Lexington%' ) )
                        AND ASSMD_DIRECT_CD = 'A'
                        AND ( CAST(INCEPT__1 AS DATETIME) BETWEEN '07/01/2004'
                                                          AND '12/31/2004' )
                   THEN 0
                   WHEN INSRD_CD IN ( 'AWAR' )
                        AND LOB_CD IN ( 'C1A', 'ENERGY', 'ENER' )
                        AND CAST(INCEPT__1 AS DATETIME) BETWEEN '10/01/2004'
                                                        AND   '05/31/2006'
                   THEN 14.0000 / 34.0000
                   WHEN INSRD_CD IN ( 'AWAR' )
                        AND LOB_CD IN ( 'C1A', 'ENERGY', 'ENER' )
                        AND CAST(INCEPT__1 AS DATETIME) BETWEEN '06/01/2006'
                                                        AND   '05/31/2007'
                   THEN 21.5000 / 41.5000
                   WHEN INSRD_CD IN ( 'AWAR' )
                        AND LOB_CD IN ( 'C1A', 'ENERGY', 'ENER' )
                        AND CAST(INCEPT__1 AS DATETIME) BETWEEN '06/01/2007'
                                                        AND   '12/31/2007'
                   THEN .80
                   WHEN INSRD_CD IN ( 'AWAR' )
                        AND CAST(INCEPT__1 AS DATETIME) BETWEEN '10/01/2004'
                                                        AND   '09/30/2005'
                   THEN 35.0000 / 55.0000
                   WHEN INSRD_CD IN ( 'AWAR' )
                        AND CAST(INCEPT__1 AS DATETIME) BETWEEN '10/01/2005'
                                                        AND   '03/31/2006'
                   THEN 45.0000 / 65.0000
                   WHEN INSRD_CD IN ( 'AWAR' )
                        AND CAST(INCEPT__1 AS DATETIME) BETWEEN '04/01/2006'
                                                        AND   '10/31/2006'
                   THEN 35.0000 / 55.0000
                   WHEN INSRD_CD IN ( 'AWAR' )
                        AND CAST(INCEPT__1 AS DATETIME) < '10/01/2004'
                   THEN 0.8500
                   WHEN INSRD_CD IN ( 'AWAR' )
                        AND CAST(INCEPT__1 AS DATETIME) BETWEEN '10/01/2004'
                                                        AND   '1/1/2008'
                   THEN 25.0000 / 45.0000
                   WHEN INSRD_CD IN ( 'AWAU', 'NUIC', 'AWACUS', 'AWAE' )
                        AND CAST(INCEPT__1 AS DATETIME) < '1/1/2008' 
                   THEN 0.85
                   WHEN INSRD_CD IN ( 'AWAE', 'AWAR' )
                        AND CAST(INCEPT__1 AS DATETIME) > '12/31/2007'
                   THEN 0.85
                   WHEN INSRD_CD IN ( 'AWAU', 'NUIC', 'AWACUS' )
                        AND CAST(INCEPT__1 AS DATETIME) > '12/31/2007'
                   THEN 0.70
                   WHEN INSRD_CD = 'AWAC' THEN 1.0
                   WHEN INSRD_CD IN ( 'AWLB', 'AWSW','AWLL','AWAL') THEN 0
					END 
   ,ICPFLAG = CASE WHEN CAST(INCEPT__1 AS DATETIME) > '12/31/2007'
                   THEN 'Gross'
                   ELSE 'Net'
					END 
FROM    EDW_STAGING.dbo.STG_CLM_TDS_TransactionBase STG_CLM_TDS_TransactionBase
        LEFT OUTER JOIN #MAP_POLICY_DIRECT MP 
			ON STG_CLM_TDS_TransactionBase.SectionCode  = MP.PLCY_SECT_CD
WHERE   ICPFlag = 'Uncoded'



-- clean up
DROP TABLE #map_policy_direct

                                                                                                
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

END



