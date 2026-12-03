-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_STG_CBE_Policy_AdditionalColumns



CREATE PROCEDURE [dbo].[usp_STG_CBE_Policy_AdditionalColumns]

AS

  /*****************************************************************************
            **   Name: [dbo].[usp_STG_CBE_Policy_AdditionalColumns]
            **   Desc:     updates table
            **   Tables:   [EDW_Staging].[dbo].[MAP_POLICY_COUNT_AMOUNTS]
            **         [EDW_Staging].[dbo].[MAP_POLICY_ADR]                  
            **         EDW_STAGING.dbo.stg_cbe_policy
            **    Date:			Author:             Description:
            **    ----------    ------------        ---------------------------------------
            **    9Jan2012    Suzanne Hirbour       Conversion from legacy .sql file
            **
            **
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
                                
                                        

TRUNCATE table EDW_STAGING.dbo.MAP_POLICY_COUNT_AMOUNTS
TRUNCATE table EDW_Staging.dbo.MAP_POLICY_ADR
TRUNCATE table EDW_STAGING.dbo.MAP_POLICY_PGM_PrimarySecondaryCodes
TRUNCATE table EDW_STAGING.dbo.MAP_POLICY_RevPerPolicy_PROGRAM
TRUNCATE table EDW_Staging.dbo.MAP_PGM_MGR
TRUNCATE table EDW_STAGING.dbo.MAP_POLICY_NumLawyers
TRUNCATE table EDW_STAGING.dbo.MAP_POLICY_RenewalNotMatchExpiry
TRUNCATE table EDW_Staging.dbo.MAP_AGG_DEDUCTIBLE

-- ************************************************************* Healthcare count columns

INSERT INTO [EDW_Staging].[dbo].[MAP_POLICY_COUNT_AMOUNTS]
           ([PolicyNumber]
           ,[PolicyCode]
           ,[Count Type Indicator]
           ,[Count Type]
           ,[Count Number of Units]
           ,[mamabn]
           ,[maicdt]
           ,[maekdt])
			SELECT ltrim(rtrim(maporf)) as [PolicyNumber]
			, mamanu+mamase as PolicyCode
			,AVAVCD as [Count Type Indicator]
			,ltrim(rtrim(AVAVDS)) as [Count Type]
			,COCVN1 as [Count Number of Units]
			,mamabn
			,maicdt
			,maekdt
			FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA 
				INNER JOIN   SRC_GENIUS_DB.dbo.ZUSKDF00_Section ZUSK 
						ON ZUMA.MAMANU = ZUSK.SKMANU 
							AND ZUMA.MAMASE = ZUSK.SKMASE 
				INNER JOIN  SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail ZUSF 
						ON ZUSK.SKMANU = ZUSF.SFMANU 
							AND ZUSK.SKMASE = ZUSF.SFMASE 
							AND ZUSK.SKRKRS = ZUSF.SFRKRS 
				INNER JOIN  SRC_GENIUS_DB.dbo.ZUCODF00_Coverage ZUCO 
						ON ZUSF.SFMANU = ZUCO.COMANU 
							AND ZUSF.SFMASE = ZUCO.COMASE 
							AND ZUSF.SFRKRS = ZUCO.CORKRS 
							AND ZUSF.SFSDSQ = ZUCO.COSDSQ 
				LEFT OUTER JOIN	  SRC_GENIUS_DB.dbo.ZHAVDF00_Value ZHAV 
						ON ZUCO.COCV1L = ZHAV.AVVLCD 
						AND ZUCO.COCV1F = ZHAV.AVAVCD
			WHERE     (ZUCO.COCV1L = 'CN') and COCTCO= 'DATA' 
					and AVAVCD is not null 

update EDW_STAGING.dbo.stg_cbe_policy
	set CountType=amt.[Count Type]
		,CountAmount=amt.[Count Number of Units]
FROM EDW_STAGING.dbo.stg_cbe_policy pol
	inner join EDW_STAGING.dbo.MAP_POLICY_COUNT_AMOUNTS amt 
		on amt.PolicyNumber = pol.PolicyReferenceID


-- ************************************************************* PL ADR Column / CASG Hazard Group
INSERT INTO [EDW_Staging].[dbo].[MAP_POLICY_ADR]
           ([PolicyNumber]
           ,[ADRLevel])
	SELECT DISTINCT   ZUMA.MAPORF AS PolicyNumber
			, ltrim(rtrim(ZHAV.AVAVDS)) as ADRLevel
	FROM         SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA 
					INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section ZUSK 
						ON ZUMA.MAMANU = ZUSK.SKMANU 
							AND ZUMA.MAMASE = ZUSK.SKMASE 
                    INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail ZUSF 
						ON ZUSK.SKMANU = ZUSF.SFMANU 
							AND ZUSK.SKMASE = ZUSF.SFMASE 
							AND ZUSK.SKRKRS = ZUSF.SFRKRS 
                    INNER JOIN  SRC_GENIUS_DB.dbo.ZHAVDF00_Value ZHAV 
						ON ZUSF.SFSFL5 = ZHAV.AVVLCD 
							AND ZUSF.SFSFV5 = ZHAV.AVAVCD
	WHERE     ZUMA.MAMAPC in ('CASP', 'CASPQ', 'CASGU', 'CASG', 'CASGQU', 'CASGQ')



UPDATE EDW_STAGING.dbo.STG_CBE_POLICY
	SET ADRLevel=adr.ADRLevel
from EDW_STAGING.dbo.STG_CBE_POLICY pol
		inner join EDW_Staging.dbo.MAP_POLICY_ADR adr
			on adr.policynumber=pol.policyreferenceid


-- ************************************************************* PROGRAM Primary and Secondary Class
--MZCO07 = Primary Code
-- MZCO08 = Secondary Code


INSERT INTO [EDW_Staging].[dbo].[MAP_POLICY_PGM_PrimarySecondaryCodes]
           ([PolicyNumber]
           ,[PGM_PrimaryCode]
           ,[PGM_SecondaryCode])
SELECT   ltrim(rtrim(MAPORF)) as PolicyNumber
		,ltrim(rtrim(MZCO07)) as PGM_PrimaryCode
		,ltrim(rtrim(MZCO08)) as PGM_SecondaryCode
FROM SRC_GENIUS_DB.dbo.ZHAVDF00_Value ZHAV 
	RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ZUCEDF00_CoverageEndorsement ZUCE 
    INNER JOIN  SRC_GENIUS_DB.dbo.ZUSKDF00_Section ZUSK 
		ON ZUCE.CEMANU = ZUSK.SKMANU 
			AND ZUCE.CEMASE = ZUSK.SKMASE 
			AND ZUCE.CERKRS = ZUSK.SKRKRS 
	INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA 
		ON ZUCE.CEMANU = ZUMA.MAMANU 
			AND ZUCE.CEMASE = ZUMA.MAMASE 
		ON ZHAV.AVVLCD = ZUCE.CECV1L 
			AND ZHAV.AVAVCD = ZUCE.CECV1F 
    LEFT OUTER JOIN  SRC_GENIUS_DB.dbo.ZUM0DF00 ZUM0 
		ON ZUCE.CEMANU = ZUM0.M0MANU 
			AND ZUCE.CEMASE = ZUM0.M0MASE 
			AND ZUCE.CERKRS = ZUM0.M0RKRS 
			AND ZUCE.CESDSQ = ZUM0.M0SDSQ 
			AND ZUCE.CECVSQ = ZUM0.M0CVSQ 
	LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHCVDF00 ZHCV 
    RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ZUMZDF00 ZUMZ 
		ON ZHCV.CVV243 = ZUMZ.MZCO01 
		ON ZUM0.M0EDSG = ZUMZ.MZEDSG 
			AND ZUCE.CEEDNO = ZUMZ.MZVENM 
    LEFT OUTER JOIN  SRC_GENIUS_DB.dbo.ZHKTDF00_CoverageType ZHKT 
		ON ZHKT.KTCTCO = ZUCE.CECTCO 
	LEFT OUTER JOIN  EDW_Staging.dbo.STG_CBE_Narrative ZNNRDF00 
		ON ZNNRDF00.NarrativeGroupCode = ZUCE.CECVNG
WHERE     CECTCO='OCC' 
		and mamapc = 'CASPP'
		and ltrim(rtrim(ZUMZ.MZCO07)) <> ''
--and ZUMA.MAPORF = 'SG01001/001' 
--MZCO07 = Primary Code
-- MZCO08 = Secondary Code

update EDW_STAGING.dbo.STG_CBE_Policy 
	set PGM_PrimaryClass = ps.PGM_PrimaryCode
		, PGM_SecondaryClass = ps.PGM_SecondaryCode
from EDW_STAGING.dbo.STG_CBE_Policy pol
	inner join EDW_STAGING.dbo.MAP_POLICY_PGM_PrimarySecondaryCodes ps
		on ps.PolicyNumber=pol.PolicyReferenceID

-- ************************************************************* PROGRAM Rev per policy

-- Al Fantuzzi has asked me to advise how the revenue figures supplied by SGI can be picked up from Genius.  
-- The point to note is that revenues are stored against the policy for SGI, not the assured.
 
-- This SQL extracts the revenue per policy:

INSERT INTO [EDW_Staging].[dbo].[MAP_POLICY_RevPerPolicy_PROGRAM]
           ([PolicyNumber]
           ,[RevenuePerPolicy])
           
           SELECT     LTRIM(RTRIM(SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAPORF)) AS PolicyNumber
						, SRC_GENIUS_DB.dbo.ZUMYDF00.MYENU5 AS RevenuePerPolicy
			FROM         SRC_GENIUS_DB.dbo.ZUMADF00_Master 
							INNER JOIN  SRC_GENIUS_DB.dbo.ZUCODF00_Coverage 
								ON  SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAMANU = SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COMANU 
									AND SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAMASE = SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COMASE 
							INNER JOIN   SRC_GENIUS_DB.dbo.ZUM0DF00 
								ON SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COMANU = SRC_GENIUS_DB.dbo.ZUM0DF00.M0MANU 
									AND  SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COMASE = SRC_GENIUS_DB.dbo.ZUM0DF00.M0MASE 
									AND  SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COCVSQ = SRC_GENIUS_DB.dbo.ZUM0DF00.M0CVSQ 
							INNER JOIN  SRC_GENIUS_DB.dbo.ZUMYDF00 
								ON SRC_GENIUS_DB.dbo.ZUM0DF00.M0EDSG = SRC_GENIUS_DB.dbo.ZUMYDF00.MYEDSG
			WHERE     (SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAMAPC = 'CASPP') 
					AND (SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COCTCO = 'OCC')
	

update EDW_STAGING.dbo.STG_CBE_Policy 
	set PGM_RevenuePerPolicy = rp.RevenuePerPolicy
from EDW_STAGING.dbo.STG_CBE_Policy pol
	inner join EDW_STAGING.dbo.MAP_POLICY_RevPerPolicy_PROGRAM rp
		on rp.PolicyNumber=pol.PolicyReferenceID

-- status catch code
update EDW_STAGING.dbo.STG_CBE_Policy 
	set PolicyStatusCode = '-9999'
where PolicyStatusCode = ' '

-- Program Manager


INSERT INTO [EDW_Staging].[dbo].[MAP_PGM_MGR]
           ([PolicyNumber]
           ,[PolicyCode]
           ,[PGM_ProgramManager])
           
	select ltrim(rtrim(maporf)) as PolicyNumber
			,ltrim(rtrim(mamanu)) + ltrim(rtrim(mamase)) as PolicyCode
			,ltrim(rtrim(avavds)) as PGM_ProgramManager
		from src_genius_db.dbo.zumadf00_master zuma
			inner join src_genius_db.dbo.ZHAVDF00_Value zhav 
				on zhav.avavcd = zuma.mama2v
		where mama2w = 'PM'
			and avvlcd = 'PM'


Update EDW_Staging.dbo.Stg_cbe_policy
	set PGM_ProgramManager = pgm.PGM_ProgramManager
from EDW_Staging.dbo.Stg_cbe_policy pol
	inner join EDW_Staging.dbo.MAP_PGM_MGR pgm
		on pgm.PolicyNumber = pol.PolicyReferenceID

-- policy source
Update EDW_Staging.dbo.Stg_cbe_policy
set PolicySource = 'GENIUS'

-- Property Aggregate Deductible fields
-- AggregateDeductibleFlag, AggregateAmount and MaintenanceDeductible
-- ALTER TABLE dbo.STG_CBE_Policy ADD
--	AggregateDeductibleFlag varchar(10) NULL,
--	AggregateAmount varchar(50) NULL,
--	MaintenanceDeductible varchar(50) NULL
-- GO




INSERT INTO [EDW_Staging].[dbo].[MAP_AGG_DEDUCTIBLE]
           ([PolicyNumber]
           ,[PolicyCode]
           ,[ProductCode]
           ,[AggregateDeductibleFlag]
           ,[AggregateAmount]
           ,[MaintenanceDeductible])
SELECT ltrim(rtrim(maporf)) as PolicyNumber
		, ltrim(rtrim(mamanu)) + ltrim(rtrim(mamase)) as PolicyCode
		,ltrim(rtrim(mamapc)) as ProductCode
		, ltrim(rtrim(myco14)) as AggregateDeductibleFlag
		, ltrim(rtrim(myenu9)) as AggregateAmount
		, ltrim(rtrim(myenu0)) as MaintenanceDeductible
		
	FROM         SRC_GENIUS_DB.dbo.ZUMADF00_Master INNER JOIN
                      SRC_GENIUS_DB.dbo.ZUCODF00_Coverage ON 
                      SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAMANU = SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COMANU AND 
                      SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAMASE = SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COMASE INNER JOIN
                      SRC_GENIUS_DB.dbo.ZUM0DF00 ON SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COMANU = SRC_GENIUS_DB.dbo.ZUM0DF00.M0MANU AND 
                      SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COMASE = SRC_GENIUS_DB.dbo.ZUM0DF00.M0MASE AND 
                      SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COCVSQ = SRC_GENIUS_DB.dbo.ZUM0DF00.M0CVSQ INNER JOIN
                      SRC_GENIUS_DB.dbo.ZUMYDF00 ON SRC_GENIUS_DB.dbo.ZUM0DF00.M0EDSG = SRC_GENIUS_DB.dbo.ZUMYDF00.MYEDSG
	WHERE     (SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAMAPC IN ('PROP', 'PROPSB', 'PROPU', 'PROPQU')) 
				AND  (SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COCTCO = 'OCC') 
				AND (SRC_GENIUS_DB.dbo.ZUMYDF00.MYCO14 = 'Y')
		 

Update EDW_Staging.dbo.Stg_cbe_policy
set AggregateDeductibleFlag = agg.AggregateDeductibleFlag
	,AggregateAmount = agg.AggregateAmount
	,MaintenanceDeductible = agg.MaintenanceDeductible
from EDW_Staging.dbo.Stg_cbe_policy pol
	inner join EDW_Staging.dbo.MAP_AGG_DEDUCTIBLE agg
		on agg.PolicyCode = pol.PolicyCode

-- update sub product
update EDW_Staging.dbo.Stg_cbe_policy
	set PolicySubProduct = lob.region_subproduct
from EDW_Staging.dbo.Stg_cbe_policy pol
		inner join EDW_STAGING.dbo.MAP_LOB lob
			on pol.policycode= lob.policycode


-- number of lawyers
-- If product is CASP or CASPQ, then If Coverage type = Occurrence (OCC) then set Number_of_Lawyers (new field) = MZENU5
INSERT INTO [EDW_Staging].[dbo].[MAP_POLICY_NumLawyers]
           ([PolicyNumber]
           ,[NumberOfLawyers])
	SELECT ltrim(rtrim(maporf)) as PolicyNumber
			,myenu5 as NumberOfLawyers  -- soon to be myenu5              
	FROM         SRC_GENIUS_DB.dbo.ZUMADF00_Master INNER JOIN
                      SRC_GENIUS_DB.dbo.ZUCODF00_Coverage ON 
                      SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAMANU = SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COMANU AND 
                      SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAMASE = SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COMASE INNER JOIN
                      SRC_GENIUS_DB.dbo.ZUM0DF00 ON SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COMANU = SRC_GENIUS_DB.dbo.ZUM0DF00.M0MANU AND 
                      SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COMASE = SRC_GENIUS_DB.dbo.ZUM0DF00.M0MASE AND 
                      SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COCVSQ = SRC_GENIUS_DB.dbo.ZUM0DF00.M0CVSQ INNER JOIN
                      SRC_GENIUS_DB.dbo.ZUMYDF00 ON SRC_GENIUS_DB.dbo.ZUM0DF00.M0EDSG = SRC_GENIUS_DB.dbo.ZUMYDF00.MYEDSG
	WHERE     (SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAMAPC IN ('CASP', 'CASPQ')) 
				AND (SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COCTCO = 'OCC') 
				AND (SRC_GENIUS_DB.dbo.ZUMYDF00.MYENU5 <> 0)


update EDW_Staging.dbo.Stg_cbe_policy
	set NumLawyers = nl.NumberOfLawyers
from EDW_Staging.dbo.Stg_cbe_policy pol
	inner join EDW_STAGING.dbo.MAP_POLICY_NumLawyers  nl
		on pol.policyreferenceid= nl.PolicyNumber

-- Renewal not match expiry
INSERT INTO [EDW_Staging].[dbo].[MAP_POLICY_RenewalNotMatchExpiry]
           ([PolicyNumber]
           ,[RenewalNotMatchExpiry])
	SELECT ltrim(rtrim(maporf)) as PolicyNumber
			, ltrim(rtrim(myco13)) as RenewalNotMatchExpiry
  FROM         SRC_GENIUS_DB.dbo.ZUMADF00_Master INNER JOIN
                      SRC_GENIUS_DB.dbo.ZUCODF00_Coverage ON 
                      SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAMANU = SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COMANU AND 
                      SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAMASE = SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COMASE INNER JOIN
                      SRC_GENIUS_DB.dbo.ZUM0DF00 ON SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COMANU = SRC_GENIUS_DB.dbo.ZUM0DF00.M0MANU AND 
                      SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COMASE = SRC_GENIUS_DB.dbo.ZUM0DF00.M0MASE AND 
                      SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COCVSQ = SRC_GENIUS_DB.dbo.ZUM0DF00.M0CVSQ INNER JOIN
                      SRC_GENIUS_DB.dbo.ZUMYDF00 ON SRC_GENIUS_DB.dbo.ZUM0DF00.M0EDSG = SRC_GENIUS_DB.dbo.ZUMYDF00.MYEDSG
WHERE     (SRC_GENIUS_DB.dbo.ZUMADF00_Master.MAMAPC IN ('CASP', 'CASPQ')) 
				AND (SRC_GENIUS_DB.dbo.ZUCODF00_Coverage.COCTCO = 'OCC') 
				AND (LTRIM(RTRIM(SRC_GENIUS_DB.dbo.ZUMYDF00.MYCO13)) <> '')
      

update EDW_Staging.dbo.Stg_cbe_policy
	set RenewalNotMatchExpiry = nl.RenewalNotMatchExpiry
from EDW_Staging.dbo.Stg_cbe_policy pol
	inner join EDW_STAGING.dbo.MAP_POLICY_RenewalNotMatchExpiry  nl
		on pol.policyreferenceid= nl.PolicyNumber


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




