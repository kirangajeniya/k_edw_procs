-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_GENIUS_CEAR


--exec EDW_PREPROD.dbo.usp_load_LOOKUP_GENIUS_CEAR

CREATE PROCEDURE dbo.usp_load_LOOKUP_GENIUS_CEAR
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_GENIUS_CEAR
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_GENIUS_CEAR.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		03/06/2019	Tom Pickrell       Initial version.
	**      24/06/2020  Jerry Fernandez    Added Deductible Type (SD-1679)
	**      15/09/2020  Jerry Fernandez    Removed join on Zuco Coverage to allow deductible type ALOP to come through
	**      10/10/2020  Jerry Fernandez    Added New field SectionType
	**      02/15/2021  Jerry Fernandez    Added Exposure Written Field (Openbox)
	**      03/01/2021  Jerry Fernandez    ADDED the PML fields as well 
	**      25/05/2021  Jerry Fernandez    Updated NULL values to 0.00
    **      11/08/2022  ststeedman         SD-1679 Added dtPeriodTo to join to prevent duplications on TIV revaluation
    **      2022-08-12  ststeedman         SD-1679 Removed dodgy join that was causing a duplication for P26001H20C (LSD66557)
    **      2022-09-02  ststeedman         SD-1679 dPMLPC Ignored if present in Section Detail and non-zero
    **      2022-09-07  ststeedman         SD-1679 TPLDeductible not working for some policies due to wrong selection criteria [Description] instead of [SectionType]
    **                                             Incorrect application of dROE on several columns - should be /, not *
    *       2022-09-08  ststeedman         SD-1679 Using dROE for the AWTSIUSD Calculation
	*       2023-09-08  Robert McGonigle   Updated for OB EDW2.
    *       2024-12-17  ststeedman         SD-319421 Arithmetic overflow on Lookup_Genius_CEAR Change CAST to numeric(16,2)
	******************************************************************************/
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
	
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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION

        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_CEAR;

         INSERT  INTO EDW_PREPROD.dbo.LOOKUP_CEAR
                ( PolicyNumber ,
                  PolicyCode ,
                  SectionDetailCode ,
                  Description ,
                  LOBCode ,
                  LOB ,
				  SectionType,
				  DeductibleType,
				  PMLAmount,
				  PMLAmountUSD,
				  PMLPercent,
				  AWTSI,
				  AWTSIUSD,
				  TSIORIG,
				  TSIUSD,
				  WorksGeneral ,
                  WorksGeneralUSD ,
                  Maintenance ,
                  MaintenanceUSD ,
                  TestingCommissioning ,
                  TestingCommissioningUSD ,
                  CoverageExchangeRate ,
				  ALOPDeductible ,
				  TPLDeductible 

				  )
                SELECT DISTINCT
                        zuma.MAPORF COLLATE Latin1_General_CI_AI PolicyNumber ,
                        MAMANU + zuma.MAMASE COLLATE Latin1_General_CI_AI PolicyCode ,
                        MAMANU + zuma.MAMASE + zusk.SKRKRS + zusf.SFSDSQ COLLATE Latin1_General_CI_AI SectionDetailCode,
                        zusf.SFSFTL Description ,
                        zusf.SFC2CD LOBCode ,
                        C2C2DS AS LOB ,
						ST.C4C4DS AS SectionType, 
						DT.AVAVDS DeductibleType,
						PMLAmount =  pml.COCVLA ,
						PMLAmountUSD = pml.COCVLA * pml.COEAEA   ,
						PMLPercent =   pml.COCVPR  ,
						AWTSI =   prem.COCVLA ,
						AWTSIUSD = prem.COCVLA * prem.COEAEA,
						PercentTSI = zuco.COCVLA,
						PercentTSIUSD = zuco.COCVLA * zuco.COEAEA,
                        WorksGeneral = case WHEN ST.C4C4DS ='Material Damage' then zuco.COCVAP else 0.00 END ,
                        zuco.COCVAP * zuco.COEAEA WorksGeneralUSD ,
                        zuco.CORAAM Maintenance ,
                        zuco.CORAAM * zuco.COEAEA MaintenanceUSD ,
                        zuco.COXSAM TestingCommissioning ,
                        zuco.COXSAM * zuco.COEAEA TestingCommissioningUSD ,
                        zuco.COEAEA CoverageExchangeRate ,
						ALOPDeductible = case WHEN DT.AVAVDS ='Days' then zuco.COCVAP ELSE 0.00 END,
						TPLDeductible = CASE WHEN ST.C4C4DS ='Third Party liability' then zuco.COCVAP else 0.00 END -- 2022-09-07 ststeedman
						from  SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON MAMANU = SKMANU
                                                              AND MAMASE = SKMASE
                                                              AND SKRECD = 'F05' -- Layer level
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail zusf ON SKMANU = SFMANU
                                                              AND SKMASE = SFMASE
                                                              AND SKRKRS = SFRKRS
                                                              --AND SFC4CD = 'MATD' -- Section Type = Material Damage
						INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage pml ON SFMANU = pml.COMANU
                                                              AND SFMASE = pml.COMASE
                                                              AND SFRKRS = pml.CORKRS
                                                              AND SFSDSQ = pml.COSDSQ 
                                                              AND pml.COCTCO = 'PML'
										INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage prem ON SFMANU = prem.COMANU
                                                              AND SFMASE = prem.COMASE
                                                              AND SFRKRS = prem.CORKRS
                                                              AND SFSDSQ = prem.COSDSQ 
                                                              AND prem.COCTCO = 'prem'
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON SFMANU = zuco.COMANU
                                                              AND SFMASE = zuco.COMASE
                                                              AND SFRKRS = zuco.CORKRS
                                                              AND SFSDSQ = zuco.COSDSQ 
                                                              AND zuco.COCTCO = 'INFO'
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                              AND zuco.COMASE = zum0.M0MASE
                                                              AND zuco.COCVSQ = zum0.M0CVSQ
                                                              AND zuco.CORKRS = zum0.M0RKRS
                                                              AND zuco.COSDSQ = zum0.M0SDSQ
                        INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
                        INNER JOIN SRC_GENIUS_DB.dbo.ZHC2DF00_Class2 ON C2C2CD = zusf.SFC2CD
						INNER JOIN [SRC_GENIUS_DB].[dbo].[ZHC4DF00_Class4] ST ON C4C4CD = ZUSF.SFC4CD
						INNER JOIN SRC_GENIUS_DB.dbo.ZHAVDF00_Value dt
										on zuco.COCV1L = dt.AVVLCD
										AND zuco.COCV1F= dt.AVAVCD 
									
							WHERE   1 = 1
							and zusf.SFSFTL <> 'POLICY INFORMATION'
							AND MAMAPC IN ( 'CEAR', 'CEARSB' )
					union all
					select TT.PolicyNumber
                     , TT.PolicyCode
                     , TT.SectionDetailCode
                     , TT.Description
                     , TT.LOBCode
                     , TT.LOB
                     , TT.SectionType
                     , TT.DeductibleType
                     , TT.PMLAmount
                     , TT.PMLAmountUSD
					 , PMLPERCENT = cast(coalesce(nullif(TT.dPMLPC, 0.00), (TT.PMLAmountUSD/(nullif(AWTSIUSD, 0)))*100,0) as decimal(16,2))
                     --, TT.AW_SHARE
                     , TT.AWTSI
                     , TT.AWTSIUSD
                     , TT.TSIORIG
					 , TT.TSIUSD
                     , TT.dWorksGeneral
                     , TT.WorksGeneralUSD
                     , TT.dTestingCommissioning
                     , TT.dTestingCommissioningUSD
                     , TT.dMaintenance
                     , TT.dMaintenanceUSD
                     , TT.dROE
                     , TT.dALOPDeductible
                     , TT.dTPLDeductible 
					 from
                (
				select DISTINCT 
				p.PolicyReferenceID as PolicyNumber,
				sPolicyReference COLLATE Latin1_General_CI_AI AS PolicyCode,
				'LSD' + cast(ps.lOriginalPolicySectionKey as varchar(11)) COLLATE Latin1_General_CI_AI SectionDetailCode ,
				ps.sSectionDescription [Description],
				p.LineOfBusinessCode LOBCode,
				ps.sTypeOfSection as LOB
				, st.sDescription AS SectionType
				, ded.sCode as DeductibleType
				, PMLAmount = PS.dTechnicalExposure
				, PMLAmountUSD = cast(PS.dTechnicalExposure / dROE as decimal(16,2))
			    , ps.dPMLPC
				, AW_SHARE = dWrittenLinePC
				-- , AWTSI = isnull(ps.NTSITIV,nullif(tiv.NTSITIV,0)) * (dWrittenLinePC/100)
				-- , AWTSIUSD = cast(isnull(ps.NTSITIV,nullif(tiv.NTSITIV,0))/ ps.dLimitROE as decimal(16,2)) *  (dWrittenLinePC/100)
				-- , TSIORIG = isnull(ps.NTSITIV , nullif(tiv.NTSITIV,0))
				-- , TSIUSD = isnull(ps.NTSITIV/PS.dROE , nullif(tiv.NTSITIV/PS.dROE,0))
                -- 2022-08-12 ststeedman SD-1679 Removed dodgy join that was causing a duplication for P26001H20C (LSD66557)
				, AWTSI = isnull(ps.NTSITIV * (dWrittenLinePC / 100.0), 0.00)
				, AWTSIUSD = isnull(cast(ps.NTSITIV / ps.dROE as decimal(16,2)) * (dWrittenLinePC / 100.0), 0.00)
				, TSIORIG = isnull(ps.NTSITIV, 0.00)
				, TSIUSD = isnull(ps.NTSITIV / PS.dROE, 0.00)
                , isnull(dWorksGeneral, 0.00) dWorksGeneral
				, isnull(dWorksGeneral / ps.dROE, 0.00) WorksGeneralUSD -- 2022-09-07 ststeedman Incorrect application of dROE on several columns - should be /, not *
				, isnull(dTestingCommissioning, 0.00) dTestingCommissioning
				, isnull(dTestingCommissioning / PS.dROE, 0.00) dTestingCommissioningUSD -- 2022-09-07 ststeedman Incorrect application of dROE on several columns - should be /, not *
				, isnull(dMaintenance, 0.00) dMaintenance
				, isnull(dMaintenance / ps.dROE, 0.00) dMaintenanceUSD -- 2022-09-07 ststeedman Incorrect application of dROE on several columns - should be /, not *
				, isnull(PS.dROE, 0.00) dROE
				, isnull(dALOPDeductible, 0.00) dALOPDeductible
				, isnull(dTPLDeductible, 0.00) dTPLDeductible
					FROM SRC_LLOYDS_DB.dbo.PolicySection PS
						join SRC_LLoyds_DB.dbo.PolicySectionLimit PSL
							on PS.lPolicySectionKey = PSL.lPolicySectionKey
						--join Edw_Staging.dbo.STG_CBE_Policy_LLYDS P
						join Edw_Staging.openbox.Policy P
							on PS.lPolicyActivityKey=P.lPolicyActivityKey
						join SRC_LLOYDS_DB.[dbo].[OnshoreConstructionDeductionType] DED
							on PS.OnshoreConstructionDeductionTypeKey = DED.OnshoreConstructionDeductionTypeKey
						join src_lloyds_db.dbo.[OnshoreConstructionSectionType] st
							on ps.OnshoreConstructionSectionTypeKey = st.lOnshoreConstructionSectionTypeKey
                        -- 2022-08-12 ststeedman Removed this join as it seems to be rubbish, as discussed with Jo Bullock, SD-1679
						-- join (select distinct
                        --                  lPolicyFolderKey,
                        --                 --  dtPeriodTo,   -- ststeedman 2022-08-11 de-duplication added dtPeriodTo SD-1679
                        --                  NTSITIV as NTSITIV
						-- 			from src_lloyds_db.[dbo].[PolicySection] 
						-- 			where OnshoreConstructionSectionTypeKey = 1 and NTSITIV is not null) tiv
						-- 	on PS.lPolicyFolderKey = TIV.lPolicyFolderKey
                        --     -- and ps.dtPeriodTo = tiv.dtPeriodTo
				)TT

		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     etl.dbo.DAY
                                       WHERE    today = 1
                                     )    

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
                ROLLBACK TRANSACTION;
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

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

