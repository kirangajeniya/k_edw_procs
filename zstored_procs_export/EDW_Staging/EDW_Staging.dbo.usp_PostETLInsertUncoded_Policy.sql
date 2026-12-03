-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_PostETLInsertUncoded_Policy


CREATE PROCEDURE [dbo].[usp_PostETLInsertUncoded_Policy]

AS

  /*****************************************************************************
            **   Name: [dbo].[usp_PostETLInsertUncoded_Policy]
            **   Desc:     updates table
            **   Tables:   Edw_Staging- multi table update
            **               
            **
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
                             
/*

Policy Staging Tables Insert Uncoded List

1. STG_CBE_BRANCH
2. STG_CBE_AccumulationSeq
3. STG_CBE_BrokerContact
4. STG_CBE_BrokerContactOriginal
5. STG_CBE_CANCELTERMS
6. STG_CBE_Construction
7. STG_CBE_CountryOfOrigin
8. STG_CBE_InwardOutward
9. STG_CBE_JournalType
10.STG_CBE_LineOfBusiness
11.STG_CBE_NAIC
12.STG_CBE_CompanyNAIC
13.STG_CBE_DomicileState
14.STG_CBE_NewRenewal
15.STG_CBE_NUMINSTALLMENTS
16.STG_CBE_OriginalCurrency
17.STG_CBE_POLICYCOVERAGETYPE
18.STG_CBE_POLICYFORM
19.STG_CBE_PolicyInternalStatus
20.STG_CBE_PolicyRecordType
21.STG_CBE_Area_2
22.STG_CBE_Area_3
23.STG_CBE_CaptiveCompany
24.STG_CBE_UNDERWRITER
25.STG_CBE_UA
26.STG_CBE_RiskLocation
27.STG_CBE_RevenueCode
28.STG_CBE_REASON
29.STG_CBE_PUC
30.STG_CBE_POLICYTYPE
31.STG_CBE_GrossRI
32.STG_CBE_PremiumFlag
33.STG_CBE_Company
34.STG_CBE_PRODUCTGROUP
35.STG_CBE_PRODUCT
36.STG_CBE_POLICYTERM
37.STG_CBE_PolicyStatus
38.STG_CBE_OriginalBrokerCompany
39.STG_CBE_INSTALLMENTFREQUENCY
40.STG_CBE_DomicileRegion
41.STG_CBE_DomicileCountry
42.STG_CBE_Assumed_Direct
43.STG_CBE_Renewal_Business
44.STG_CBE_WORDINGS
45.STG_CBE_UNDERLYING_LAYERS
46.STG_CBE_TransactionType
47.STG_CBE_SUBJECTIVITIES
--48.STG_CBE_SectionDetail
--49.STG_CBE_Section
50.STG_CBE_Policy
51.STG_CBE_Geo_Classification
--52.STG_CBE_Coverage
53.STG_CBE_RevenueCodeGrouping
54.STG_CBE_Authorised
55.STG_CBE_Skeleton
56.STG_CBE_TransactionOrigin
57.STG_CBE_AllocationStatus
58.STG_CBE_Department
59. STG_CBE_TransactionBranch
60. STG_CBE_PreAllocationGroup
61. Loss Adjuster
*/

-----------------------------------------------------------------------------------------------------------------------------

--1. Branch
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_BRANCH where BranchCode = '-9999')
BEGIN 
	insert into edw_staging.dbo.STG_CBE_BRANCH
                      (BranchCode, BranchName)
VALUES     ('-9999', 'Uncoded')
END


-----------------------------------------------------------------------------------------------------------------------------

--2.AccumulationSeq
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_AccumulationSeq where AccumulationSeqCode = '-9999')
BEGIN 
insert into edw_staging.dbo.STG_CBE_AccumulationSeq
                      (AccumulationSeqCode, AccumulationSeqName)
VALUES     ('-9999', 'Uncoded')
End
-----------------------------------------------------------------------------------------------------------------------------

--3.BrokerContact
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_BrokerContact where BrokerContactCode = '-9999')
BEGIN 
insert into edw_staging.dbo.STG_CBE_BrokerContact
                      (BrokerContactCode, BrokerContactName, BrokerCompanyCode, BrokerCompanyName)
VALUES     ('-9999', 'Uncoded', 'Uncoded', 'Uncoded')
End
-----------------------------------------------------------------------------------------------------------------------------

--4.BrokerContactOriginal
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_BrokerContactOriginal where PolicyCode = '-9999')
BEGIN 
insert into edw_staging.dbo.STG_CBE_BrokerContactOriginal
                      (PolicyCode,OrigBrokerContactCode, OrigBrokerContactName, OrigBrokerCompanyCode)
VALUES     ('-9999','-9999', 'Uncoded', '-9999')
End
-----------------------------------------------------------------------------------------------------------------------------
--5.CANCELTERMS
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_CANCELTERMS where CancellationTermsCode = '-9999')
BEGIN 
insert into edw_staging.dbo.STG_CBE_CANCELTERMS
                      (CancellationTermsCode, CancellationTermsName)
VALUES     ('-9999', 'Uncoded')

End
-----------------------------------------------------------------------------------------------------------------------------

--6.Construction
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_Construction where Const_Cd = '-9999')
BEGIN 
insert into edw_staging.dbo.STG_CBE_Construction
                      (Const_Cd, Const_Name)
VALUES     ('-9999', 'Uncoded')
End
-----------------------------------------------------------------------------------------------------------------------------

--7. CountryOfOrigin
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_CountryOfOrigin where CountryOfOriginCode = '-9999')
BEGIN 
insert into edw_staging.dbo.STG_CBE_CountryOfOrigin
                      (CountryOfOriginCode, CountryOfOriginName)
VALUES     ('-9999', 'Uncoded')
End
-----------------------------------------------------------------------------------------------------------------------------

--8. InwardOutward
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_InwardOutward where InwardOutwardCode = '-9999')
BEGIN 
insert into edw_staging.dbo.STG_CBE_InwardOutward
                      (InwardOutwardCode, InwardOutwardName)
VALUES     ('-9999', 'Uncoded')
End
----------------------------------------------------------------------------------------------------------------------------
--9. JournalType
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_JournalType where JournalTypeCode = '-9999')
BEGIN
insert into edw_staging.dbo.STG_CBE_JournalType
                      (JournalTypeCode, JournalTypeName)
VALUES     ('-9999', 'Uncoded')
End
-----------------------------------------------------------------------------------------------------------------------------
--10.LineOfBusiness / Transaction LOB
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_LineOfBusiness where LineOfBusinessCode = '-9999')
BEGIN
insert into edw_staging.dbo.STG_CBE_LineOfBusiness
                      (LineOfBusinessCode, LineOfBusinessName)
VALUES     ('-9999', 'Uncoded')
End



IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_TransactionLineOfBusiness where LineOfBusinessCode = '-9999')
BEGIN
insert into edw_staging.dbo.STG_CBE_TransactionLineOfBusiness
                      (LineOfBusinessCode, LineOfBusinessName)
VALUES     ('-9999', 'Uncoded')
End
-----------------------------------------------------------------------------------------------------------------------------
--11.NAIC
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_NAIC where NAICCode = '-9999')
BEGIN
insert into edw_staging.dbo.STG_CBE_NAIC
                      (NAICCode, NAICName)
VALUES     ('-9999', 'Uncoded')
End
-----------------------------------------------------------------------------------------------------------------------------
--12.CompanyNAIC
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_CompanyNAIC where CompanyCode = '-9999')
BEGIN

insert into edw_staging.dbo.STG_CBE_CompanyNAIC
                      (CompanyCode, NAICCode)
VALUES     ('-9999', '-9999')
End
-----------------------------------------------------------------------------------------------------------------------------
--13.DomicileState
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_DomicileState where StateCode = '-9999')
BEGIN
insert into edw_staging.dbo.STG_CBE_DomicileState
                      (StateCode, StateName)
VALUES     ('-9999', 'Uncoded')
End
-----------------------------------------------------------------------------------------------------------------------------
--14.NewRenewal
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_NewRenewal where NewRenewalCode = '-9999')
BEGIN
insert into edw_staging.dbo.STG_CBE_NewRenewal
                      (NewRenewalCode, NewRenewalName)
VALUES     ('-9999', 'Uncoded')
End
-----------------------------------------------------------------------------------------------------------------------------
--15.NUMINSTALLMENTS
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_NUMINSTALLMENTS where NumInstallmentsCode = '-9999')
BEGIN
insert into edw_staging.dbo.STG_CBE_NUMINSTALLMENTS
                      (NumInstallmentsCode, NumInstallmentsName)
VALUES     ('-9999', 'Uncoded')
End

-----------------------------------------------------------------------------------------------------------------------------
--16.OriginalCurrency
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_OriginalCurrency where OriginalCurrencyCode = '-9999')
BEGIN
insert into edw_staging.dbo.STG_CBE_OriginalCurrency
                      (OriginalCurrencyCode, OriginalCurrencyName)
VALUES     ('-9999', 'Uncoded')
End
-----------------------------------------------------------------------------------------------------------------------------
--17.POLICYCOVERAGETYPE
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_POLICYCOVERAGETYPE where PolicyCoverageTypeCode = '-9999')
BEGIN
insert into edw_staging.dbo.STG_CBE_POLICYCOVERAGETYPE
                      (PolicyCoverageTypeCode, PolicyCoverageTypeName)
VALUES     ('-9999', 'Uncoded')
End
-----------------------------------------------------------------------------------------------------------------------------
--18.POLICYFORM
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_POLICYFORM where PolicyFormCode = '-9999')
BEGIN
insert into edw_staging.dbo.STG_CBE_POLICYFORM
                      (PolicyFormCode, PolicyFormName)
VALUES     ('-9999', 'Uncoded')
END
-----------------------------------------------------------------------------------------------------------------------------
--19.PolicyInternalStatus
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_PolicyInternalStatus where PolicyInternalStatusCode = '-9999')
BEGIN
insert into edw_staging.dbo.STG_CBE_PolicyInternalStatus
                      (PolicyInternalStatusCode, PolicyInternalStatusName)
VALUES     ('-9999', 'Uncoded')
End

-----------------------------------------------------------------------------------------------------------------------------
--20.PolicyRecordType
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_PolicyRecordType where PolicyRecordTypeCode = '-9999')
BEGIN
insert into edw_staging.dbo.STG_CBE_PolicyRecordType
                      (PolicyRecordTypeCode, PolicyRecordTypeName)
VALUES     ('-9999', 'Uncoded')
END

-----------------------------------------------------------------------------------------------------------------------------
--21.Area_2
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_Area_2 where Area_2_CD = '-9999')
BEGIN
insert into edw_staging.dbo.STG_CBE_Area_2
                      (Area_2_CD, Area_2_Name)
VALUES     ('-9999', 'Uncoded')
END

-----------------------------------------------------------------------------------------------------------------------------
--22.Area_3
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_Area_3 where Area_3_CD = '-9999')
BEGIN
insert into edw_staging.dbo.STG_CBE_Area_3
                      (Area_3_CD, Area_3_Name)
VALUES     ('-9999', 'Uncoded')

END


-----------------------------------------------------------------------------------------------------------------------------
--23.CaptiveCompany
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_CaptiveCompany where CaptiveCompanyCode = '-9999')
BEGIN

insert into edw_staging.dbo.STG_CBE_CaptiveCompany
                      (CaptiveCompanyCode, CaptiveCompanyName, Street1, Street2, City, State, PostalCode, Country)
VALUES     ('-9999', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded')
END

-----------------------------------------------------------------------------------------------------------------------------
--24.UNDERWRITER
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_UNDERWRITER where UnderwriterCode = '-9999')
BEGIN
insert into edw_staging.dbo.STG_CBE_UNDERWRITER
                      (UnderwriterCode, UnderwriterName, FirstName, LastName)
VALUES     ('-9999', 'Uncoded', 'Uncoded', 'Uncoded')

END
-----------------------------------------------------------------------------------------------------------------------------
--25.UA
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_UA where UACode = '-9999')
BEGIN
insert into edw_staging.dbo.STG_CBE_UA
                      (UACode, UAName, FirstName, LastName)
VALUES     ('-9999', 'Uncoded', 'Uncoded', 'Uncoded')
END
----------------------------------------------------------------------------------------------------------------------------
--26.RiskLocation
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_RiskLocation where Rsk_Loc_Cd = '-9999')
BEGIN

insert into edw_staging.dbo.STG_CBE_RiskLocation
                      (Rsk_Loc_Cd, Rsk_Loc_Name)
VALUES     ('-9999', 'Uncoded')
END


-----------------------------------------------------------------------------------------------------------------------------
--27.RevenueCode
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_RevenueCode where RevenueCode = '-9999')
BEGIN

insert into edw_staging.dbo.STG_CBE_RevenueCode
                      (RevenueCode, RevenueCodeName, RevenueCodeGroupingCode)
VALUES     ('-9999', 'Uncoded', '-9999')
END

----------------------------------------------------------------------------------------------------------------------------
--28.REASON

IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_REASON where ReasonCode = '-9999')
BEGIN
insert into edw_staging.dbo.STG_CBE_REASON
                      (ReasonCode, ReasonName)
VALUES     ('-9999', 'Uncoded')

END

----------------------------------------------------------------------------------------------------------------------------
--29.PUC
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_PUC where PUCCode = '-9999')
BEGIN
insert into edw_staging.dbo.STG_CBE_PUC
                      (PUCCode, PUCName)
VALUES     ('-9999', 'Uncoded')
END
----------------------------------------------------------------------------------------------------------------------------
--30.POLICYTYPE
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_POLICYTYPE where PolicyTypeCode = '-9999')
BEGIN

insert into edw_staging.dbo.STG_CBE_POLICYTYPE
                      (PolicyTypeCode, PolicyTypeName)
VALUES     ('-9999', 'Uncoded')
END

----------------------------------------------------------------------------------------------------------------------------
--31.GrossRI
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_GrossRI where GrossRICode = '-9999')
BEGIN
insert into edw_staging.dbo.STG_CBE_GrossRI
                      (GrossRICode, GrossRIName)
VALUES     ('-9999', 'Uncoded')
END

----------------------------------------------------------------------------------------------------------------------------
--32.PremiumFlag
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_PremiumFlag where PremiumFlagCode = '-9999')
BEGIN
insert into edw_staging.dbo.STG_CBE_PremiumFlag
                      (PremiumFlagCode, PremiumFlagName)
VALUES     ('-9999', 'Uncoded')
END

----------------------------------------------------------------------------------------------------------------------------
--33.Company
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_Company where CompanyCode = '-9999')
BEGIN
insert into edw_staging.dbo.STG_CBE_Company
                      (CompanyCode, CompanyName, LegalName, AddressName, Address, AddressLine1, AddressLine2, AddressLine3, AddressLine4, AddressLine5, 
                      DomicileRegion, DomicileRegionName, DomicileCountry, DomicileCountryName, DomicileState, PostalCode, Fortune500, NAIC, MarketCapital, 
                      AnnualRevenue, DunnandBradstreetNumber, PhoneNumber, FaxNumber, SICCode, Ticker, AMBestRating, BrokerFlag, InsurerFlag, AssuredFlag, 
                      RSCBrokerFlag, OriginalBrokerFlag, CaptiveFlag, ReassuredFlag, ParticipantFlag, RPIIFlag, RPIIEffectiveFrom, RPIIEffectiveTo, ParentDBNumber, 
                      ClaimantFlag, CLM_AssuredFlag, CLM_LossBrokerFlag, DomicileStateName,PayeeFlag,SettlementFlag,TransactionBrokerFlag, TransactionInsurerFlag, 
					  TransactionAssuredFlag,SL_Licence_No,SLA_Number,TotRevenue,ULCarrierFlag,Zone,DRBrokerType,DRBrokerDesignation,DRPartnerType,DRNotForProfitFlag)
VALUES     ('-9999', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', '-9999', 'Uncoded', '-9999', 'Uncoded', 
                      '-9999', '-9999', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', '-9999', 'Uncoded', 'Uncoded', 'Y', 'Y', 'Y', 'Y', 'Y', 'Y', 'Y', 
                      'Y', 'Y', 'Uncoded', 'Uncoded', 'Uncoded', 'Y', 'Y', 'Y', 'Uncoded','Y','Y','Y','Y','Y','Uncoded','Uncoded','Uncoded','Y',
					  'Uncoded','AWAC Direct','Uncoded','Uncoded','Uncoded')
END
----------------------------------------------------------------------------------------------------------------------------
--34.PRODUCTGROUP
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_PRODUCTGROUP where ProductGroupCode = '-9999')
BEGIN
insert into edw_staging.dbo.STG_CBE_PRODUCTGROUP
                      (ProductGroupCode, ProductGroupName, ProductDepartmentCode, ProductDepartmentName, SectionCode, SectionName)
VALUES     ('-9999', 'Uncoded', '-9999', 'Uncoded', '-9999', 'Uncoded')
END
----------------------------------------------------------------------------------------------------------------------------
--35.PRODUCT
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_PRODUCT where ProductCode = '-9999')
BEGIN
insert into edw_staging.dbo.STG_CBE_PRODUCT
                      (ProductCode, ProductName)
VALUES     ('-9999', 'Uncoded')
END
----------------------------------------------------------------------------------------------------------------------------
--36.POLICYTERM
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_POLICYTERM where PolicyTermCode = '-9999')
BEGIN
insert into edw_staging.dbo.STG_CBE_POLICYTERM
                      (PolicyTermCode, PolicyTermName)
VALUES     ('-9999', 'Uncoded')

END
----------------------------------------------------------------------------------------------------------------------------
--37.PolicyStatus
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_PolicyStatus where PolicyStatusCode = '-9999')
BEGIN
insert into edw_staging.dbo.STG_CBE_PolicyStatus
                      (PolicyStatusCode, PolicyStatus)
VALUES     ('-9999', 'Uncoded')
END


----------------------------------------------------------------------------------------------------------------------------
--38.OriginalBrokerCompany
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_OriginalBrokerCompany where CompanyCode = '-9999')
BEGIN
insert into edw_staging.dbo.STG_CBE_OriginalBrokerCompany
                      (CompanyCode, CompanyName, Address1, Address2, City, Country, PostalCode, PhoneNumber, FaxNumber)
VALUES     ('-9999', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded')
END

-----------------------------------------------------------------------------------------------------------------------------
--39.INSTALLMENTFREQUENCY
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_INSTALLMENTFREQUENCY where InstallmentFrequencyCode = '-9999')
BEGIN

insert into edw_staging.dbo.STG_CBE_INSTALLMENTFREQUENCY
                      (InstallmentFrequencyCode, InstallmentFrequencyName)
VALUES     ('-9999', 'Uncoded')
END
-----------------------------------------------------------------------------------------------------------------------------
--40.DomicileRegion
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_DomicileRegion where RegionCode = '-9999')
BEGIN

insert into edw_staging.dbo.STG_CBE_DomicileRegion
                      (RegionCode, RegionName)
VALUES     ('-9999', 'Uncoded')
END
-----------------------------------------------------------------------------------------------------------------------------
--41.DomicileCountry
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_DomicileCountry where CountryCode = '-9999')
BEGIN

insert into edw_staging.dbo.STG_CBE_DomicileCountry
                      (CountryCode, CountryName)
VALUES     ('-9999', 'Uncoded')
END
----------------------------------------------------------------------------------------------------------------------------
--42.Assumed_Direct
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_Assumed_Direct where ASSMD_DIRECT_CD = '-9999')
BEGIN

insert into edw_staging.dbo.STG_CBE_Assumed_Direct
                      (ASSMD_DIRECT_CD, ASSMD_DIRECT_NAME)
VALUES     ('-9999', 'Uncoded')
END

----------------------------------------------------------------------------------------------------------------------------
--43.Renewal_Business
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_Renewal_Business where RENEW_BUS_CD = '-9999')
BEGIN

insert into edw_staging.dbo.STG_CBE_Renewal_Business
                      (RENEW_BUS_CD, RENEW_BUS_NAME)
VALUES     ('-9999', 'Uncoded')
END



-----------------------------------------------------------------------------------------------------------------------------
--44.WORDINGS
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_WORDINGS where PLCY_WRDNG_CD = '-9999')
BEGIN

insert into edw_staging.dbo.STG_CBE_WORDINGS
                      (PLCY_WRDNG_CD, PLCY_WRDNG_NAME, WRDNG_CD, WRDNG_PLCY_CD, WRDNG_END_NBR, WRDNG_SEQ, WRDNG_DOC_CD, 
                      WRDNG_START_DT, WRDNG_END_DT, WRDNG_TXT, TRANS_DT)
VALUES     ('-9999', 'Uncoded', '-9999', '-9999', '-9999', '-9999', '-9999', '01/01/1900', '01/01/1900', 'Uncoded', '01/01/1900')
END


-----------------------------------------------------------------------------------------------------------------------------
--45.UNDERLYING_LAYERS
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_UNDERLYING_LAYERS where UL_CD = '-9999')
BEGIN

insert into edw_staging.dbo.STG_CBE_UNDERLYING_LAYERS
                      (UL_CD, UL_SECT_DETL_CD, UL_VERS_NBR, UL_START_DT, UL_END_DT, UL_DESC, UL_CARRIER, UL_PLCY_NBR, UL_LIMIT, 
                      UL_PLCY_LIMIT_CURR, UL_ATTACH, UL_PLCY_ATTACH_CURR, UL_PREM, UL_PLCY_PREM_CURR, UL_EFF_DT, UL_EXP_DT, UL_LIMIT_PER_LOC, 
                      UL_LIMIT_PER_LOC_VAL, UL_DEF_IO, UL_DEF_IO_VAL, UL_GN, UL_GN_VAL, UL_RT_PER_MLLN, UL_RT_PER_MLLN_CURR, UL_TRANS_DT)
VALUES     ('-9999', '-9999', '-9999', '01/01/1900', '01/01/1900', 'Uncoded', 'Uncoded', '-9999', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 
                      '01/01/1900', '01/01/1900', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', 'Uncoded', '01/01/1900')
 END
-----------------------------------------------------------------------------------------------------------------------------
--46.TransactionType
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_TransactionType where TransactionTypeCode = '-9999')
BEGIN

insert into edw_staging.dbo.STG_CBE_TransactionType
                      (TransactionTypeCode, TransactionTypeName)
VALUES     ('-9999', 'Uncoded')

END


-----------------------------------------------------------------------------------------------------------------------------
--47.SUBJECTIVITIES
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_SUBJECTIVITIES where SUBJ_PLCY_CD = '-9999')
BEGIN

insert into edw_staging.dbo.STG_CBE_SUBJECTIVITIES
                      (SUBJ_PLCY_CD, SUBJ_CD, SUBJ_SEQ, SUBJ_NAME, SUBJ_PLCY_NBR, SUBJ_TXT, SUBJ_DUE_DT, SUBJ_ASSGND_TO, SUBJ_ENTRY_DT, 
                      SUBJ_ENTRY_TYP_CD, TRANSACTION_DATE,Policy_Transaction_Date)
VALUES     ('-9999', '-9999', '-9999', 'Uncoded', '-9999', 'Uncoded', '01/01/1900', 'Uncoded', '01/01/1900', '-9999', '01/01/1900 00:00:00','01/01/1900 00:00:00')

END

-----------------------------------------------------------------------------------------------------------------------------
/*
--48.SectionDetail
insert into edw_staging.dbo.STG_CBE_SectionDetail
                      (SectionDetailCode, SectionDetailName, SectionDetailEndorsementNumber,LOBCode,PUCCode,PLCY_SD_CONST_CD,PLCY_SD_RSK_LOC_CD,PLCY_SD_AREA_2_CD,PLCY_SD_AREA_3_CD,PLCY_SD_GEO_CLASS_CD,ProductGroup_SectionCode,Kalido_TransactionDatetime)
VALUES     ('-9999', 'Uncoded', '-9999','-9999','-9999','-9999','-9999','-9999','-9999','-9999','-9999','01/01/2001 00:00:00')
*/
-----------------------------------------------------------------------------------------------------------------------------

/*
--49.Section
insert into edw_staging.dbo.STG_CBE_Section
                      (PolicyCode, SectionCode, SectionName, SectionStatus, SectionStartDate)
VALUES     ('-9999', '-9999', 'Uncoded', 'Uncoded', '01/01/2001 00:00:00')

*/
-----------------------------------------------------------------------------------------------------------------------------
--50.Policy

IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_Policy where PolicyCode = '-9999')
BEGIN


insert into edw_staging.dbo.STG_CBE_Policy
                      (PolicyCode, PolicyName, PolicyEndorsementNumber, MasterEndorsementStartDate, MasterEndorsementEndDate, Kalido_TransactionDateTime, 
                      PolicyReferenceID, PolicyRenewalOf, LastUpdatedDate, AWAC_Percent_Share, Commission_Percent, ReasonCode, CancellationTermsCode, 
                      ProductCode, PolicyTermCode, PolicyFormCode, BranchCode, PolicyCoverageTypeCode, InwardOutwardCode, PolicyTypeCode, NewRenewalCode, 
                      InstallmentFrequencyCode, PolicyStatusCode, PolicyRecordTypeCode, CountryOfOriginCode, NoOfInstallmentsCode, Employee_UnderwriterCode, 
                      Employee_UACode, BrokerContact_BrokerCode, BrokerContact_OrigBrokerCode, Company_BrokerCode, Company_InsuredCode, 
                      Company_AssuredCode, Company_ReAssuredCode, Company_RSCBrokerCode, Company_OriginatingBrokerCode, CompanyCaptiveCode, 
			PolicyInceptionDate, PolicyExpiryDate, PolicyWrittenDate, UnderwritingYear, PolicyInternalStatusCode,PLCY_RENEW_BUS_CD,PLCY_ASSMD_DIRECT_CD,SKELETON_CD,AUTH_CD,DEPT_CD,DateRecieved,BoundDate,DateQuoted,PendingLitDate,LineOfBusinessCode,PUCCode,SectionCode,
			HQ_State, HQ_Country, HQ_Region
 )
VALUES     ('-9999', 'Uncoded', '000', '01/01/1900', '01/01/1900', '01/01/2001 00:00:00', 'Uncoded', 'Uncoded', '01/01/1900', '0', '0', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', 
                      '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', '-9999', 
                      '-9999', '-9999', '01/01/1900', '01/01/1900', '01/01/1900', '1900', '-9999','-9999','-9999','-9999','-9999','-9999','01/01/1900','01/01/1900','01/01/1900','01/01/1900','-9999','-9999','-9999','-9999','-9999','-9999')

END
-----------------------------------------------------------------------------------------------------------------------------
--51.Geo_Classification
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_Geo_Classification where GEO_CLASS_CD = '-9999')
BEGIN


insert into edw_staging.dbo.STG_CBE_Geo_Classification
                      (GEO_CLASS_CD, GEO_CLASS_NAME)
VALUES     ('-9999', 'Uncoded')                    
END
                      
-----------------------------------------------------------------------------------------------------------------------------

/*
--52.Coverage
insert into edw_staging.dbo.STG_CBE_Coverage
                      (CoverageCode, CoverageEndorsementNumber, CoverageName,Kalido_TransactionDatetime)
VALUES     ('-9999', '-9999', 'Uncoded','01/01/2001 00:00:00')

*/

-----------------------------------------------------------------------------------------------------------------------------
--53.RevenueCodeGrouping
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_RevenueCodeGrouping where RevenueCodeGroupingCode = '-9999')
BEGIN


insert into edw_staging.dbo.STG_CBE_RevenueCodeGrouping
                      (RevenueCodeGroupingCode, RevenueCodeGroupingName)
VALUES     ('-9999', 'Uncoded')
END


-----------------------------------------------------------------------------------------------------------------------------
--54.Authorised
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_Authorised where AUTH_CD = '-9999')
BEGIN

insert into edw_staging.dbo.STG_CBE_Authorised
                      (AUTH_CD, AUTH_NAME)
VALUES     ('-9999', 'Uncoded')
END

-----------------------------------------------------------------------------------------------------------------------------
--55.Skeleton
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_Skeleton where SKELETON_CD = '-9999')
BEGIN


insert into edw_staging.dbo.STG_CBE_Skeleton
                      (SKELETON_CD, SKELETON_NAME)
VALUES     ('-9999', 'Uncoded')
END


-----------------------------------------------------------------------------------------------------------------------------
--56.TransactionOrigin
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_TransactionOrigin where TRANS_ORGN_CD = '-9999')
BEGIN


insert into edw_staging.dbo.STG_CBE_TransactionOrigin
                      (TRANS_ORGN_CD, TRANS_ORGN_NAME)
VALUES     ('-9999', 'Uncoded')
END

-----------------------------------------------------------------------------------------------------------------------------
--57.AllocationStatus
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_AllocationStatus where ALLOC_STATUS_CD = '-9999')
BEGIN


insert into edw_staging.dbo.STG_CBE_AllocationStatus
                      (ALLOC_STATUS_CD, ALLOC_STATUS_NAME)
VALUES     ('-9999', 'Uncoded')
END
-----------------------------------------------------------------------------------------------------------------------------
--58.Department
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_Department where DEPT_CD = '-9999')
BEGIN


insert into edw_staging.dbo.STG_CBE_Department
                      (DEPT_CD, DEPT_NAME)
VALUES     ('-9999', 'Uncoded')

END
---------------------------------------------------------------------------------------------------------------------------
--59. TRX_Branch
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_TransactionBranch where TRX_BRANCH_CD = '-9999')
BEGIN


insert into edw_staging.dbo.STG_CBE_TransactionBranch
                      (TRX_BRANCH_CD, TRX_BRANCH_NAME)
VALUES     ('-9999', 'Uncoded')
END
---------------------------------------------------------------------------------------------------------------------------
--60. PreAllocationGroup
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_PreAllocationGroup where PREALLOC_GRP_CD = '-9999')
BEGIN


insert into edw_staging.dbo.STG_CBE_PreAllocationGroup
                      (PREALLOC_GRP_CD, PREALLOC_GRP_NAME)
VALUES     ('-9999', 'Uncoded')

END
---------------------------------------------------------------------------------------------------------------------------
--61. LossAdjuster
IF NOT EXISTS (select * from edw_staging.dbo.STG_CBE_LossAdjuster where LossAdjusterCode = '-9999')
BEGIN


insert into edw_staging.dbo.STG_CBE_LossAdjuster
                      (LossAdjusterCode, LossAdjusterName)
VALUES     ('-9999', 'Uncoded')
END
---------------------------------------------------------------------------------------------------------------------------
IF NOT EXISTS (select * from edw_staging.dbo.stg_cbe_nyftz where nyftz = '-9999')
BEGIN

insert into edw_staging.dbo.stg_cbe_nyftz 
				(nyftz, nyftz_desc) 
values (-9999,'Uncoded')
END
---------------------------------------------------------------------------------------------------------------------------
IF NOT EXISTS (select * from edw_staging.dbo.stg_cbe_aslob where aslob = '-9999')
BEGIN

insert into edw_staging.dbo.stg_cbe_aslob 
				(aslob, aslob_desc) 
values (-9999,'Uncoded')
END
---------------------------------------------------------------------------------------------------------------------------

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

