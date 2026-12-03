
/******************************************************************************************************
**
**	Date:		Author:				Description:
**	----------	------------		---------------------------------------
** 08/07/2019	Mohammad Mahmood	Convert columns to Varchar 4000 from nVarchar Max.
**									Updated the column name to the original tables (PremiumOther).
**
*******************************************************************************************************/

CREATE VIEW  [dbo].[vw_UsRiskCrime] 
AS
SELECT  Id ,
        CONVERT(VARCHAR, PolicyNumber, 4000) AS PolicyNumber ,
        PolicyEffectiveDate ,
        TransactionId ,
        CONVERT(VARCHAR, RiskId, 4000) AS RiskId ,
        CONVERT(VARCHAR, RiskNumber, 4000) AS RiskNumber ,
        CONVERT(VARCHAR, RiskDescription, 4000) AS RiskDescription ,
        ModifierIRPM ,
        ModifierExpense ,
        ModifierCommission ,
        ModifierRenewal ,
        ModifierExperience ,
        ModifierOther ,
        RiskModificationFactor ,
        EmployeeTheftLimit ,
        ClientPropertyLimit ,
        GuestPropertyLimit ,
        EmpScheduleLimit ,
        EmpExcessScheduleLimit ,
        InsideMoneyLimit ,
        InsideRobberyLimit ,
        OutsideLimit ,
        ComputerFraudLimit ,
        MoneyOrdersCounterfeitLimit ,
        FundsTransferLimit ,
        ExperienceRated ,
        ISOClassCode ,
        TheftEmployees ,
        TerrorismCoverage ,
        TerrorismPremium ,
        ForgeryAlterationsLimit ,
        ForgeryAlterationsPremium ,
        EmployeeTheftPremium ,
        ClientPropertyPremium ,
        GuestPropertyPremium ,
        EmpSchedulePremium ,
        EmpExcessSchedulePremium ,
        InsideMoneyPremium ,
        InsideRobberyPremium ,
        OutsidePremium ,
        ComputerFraudPremium ,
        MoneyOrdersCounterfeitPremium ,
        FundsTransferPremium ,
        NumberofEmployees ,
        NumberofPremises ,
        TheftOverallDeductible ,
        rsk.[CrimeOtherPremium] AS PremiumOther ,
        CONVERT(VARCHAR, ExtraField1, 4000) AS ExtraField1 ,
        CONVERT(VARCHAR, ExtraField2, 4000) AS ExtraField2 ,
        CONVERT(VARCHAR, ExtraField3, 4000) AS ExtraField3 ,
        CONVERT(VARCHAR, ExtraField4, 4000) AS ExtraField4 ,
        CONVERT(VARCHAR, ExtraField5, 4000) AS ExtraField5 ,
        CONVERT(VARCHAR, ExtraField6, 4000) AS ExtraField6 ,
        CONVERT(VARCHAR, ExtraField7, 4000) AS ExtraField7 ,
        CONVERT(VARCHAR, ExtraField8, 4000) AS ExtraField8 ,
        CONVERT(VARCHAR, ExtraField9, 4000) AS ExtraField9 ,
        CONVERT(VARCHAR, ExtraField10, 4000) AS ExtraField10 ,
        CONVERT(VARCHAR, ExtraField11, 4000) AS ExtraField11 ,
        CONVERT(VARCHAR, ExtraField12, 4000) AS ExtraField12 ,
        CONVERT(VARCHAR, ExtraField13, 4000) AS ExtraField13 ,
        CONVERT(VARCHAR, ExtraField14, 4000) AS ExtraField14 ,
        CONVERT(VARCHAR, ExtraField15, 4000) AS ExtraField15 ,
        CONVERT(VARCHAR, ExtraField16, 4000) AS ExtraField16 ,
        CONVERT(VARCHAR, ExtraField17, 4000) AS ExtraField17 ,
        CONVERT(VARCHAR, ExtraField18, 4000) AS ExtraField18 ,
        CONVERT(VARCHAR, ExtraField19, 4000) AS ExtraField19 ,
        CONVERT(VARCHAR, ExtraField20, 4000) AS ExtraField20 ,
        CONVERT(VARCHAR, ExtraField21, 4000) AS ExtraField21 ,
        CONVERT(VARCHAR, ExtraField22, 4000) AS ExtraField22 ,
        CONVERT(VARCHAR, ExtraField23, 4000) AS ExtraField23 ,
        CONVERT(VARCHAR, ExtraField24, 4000) AS ExtraField24 ,
        CONVERT(VARCHAR, ExtraField25, 4000) AS ExtraField25 ,
        CONVERT(VARCHAR, ExtraField26, 4000) AS ExtraField26 ,
        CONVERT(VARCHAR, ExtraField27, 4000) AS ExtraField27 ,
        CONVERT(VARCHAR, ExtraField28, 4000) AS ExtraField28 ,
        CONVERT(VARCHAR, ExtraField29, 4000) AS ExtraField29 ,
        CONVERT(VARCHAR, ExtraField30, 4000) AS ExtraField30 ,
        CONVERT(VARCHAR, ExtraField31, 4000) AS ExtraField31 ,
        CONVERT(VARCHAR, ExtraField32, 4000) AS ExtraField32 ,
        CONVERT(VARCHAR, ExtraField33, 4000) AS ExtraField33 ,
        CONVERT(VARCHAR, ExtraField34, 4000) AS ExtraField34 ,
        CONVERT(VARCHAR, ExtraField35, 4000) AS ExtraField35 ,
        CONVERT(VARCHAR, ExtraField36, 4000) AS ExtraField36 ,
        CONVERT(VARCHAR, ExtraField37, 4000) AS ExtraField37 ,
        CONVERT(VARCHAR, ExtraField38, 4000) AS ExtraField38 ,
        CONVERT(VARCHAR, ExtraField39, 4000) AS ExtraField39 ,
        CONVERT(VARCHAR, ExtraField40, 4000) AS ExtraField40 ,
        CONVERT(VARCHAR, ExtraField41, 4000) AS ExtraField41 ,
        CONVERT(VARCHAR, ExtraField42, 4000) AS ExtraField42 ,
        CONVERT(VARCHAR, ExtraField43, 4000) AS ExtraField43 ,
        CONVERT(VARCHAR, ExtraField44, 4000) AS ExtraField44 ,
        CONVERT(VARCHAR, ExtraField45, 4000) AS ExtraField45 ,
        CONVERT(VARCHAR, ExtraField46, 4000) AS ExtraField46 ,
        CONVERT(VARCHAR, ExtraField47, 4000) AS ExtraField47 ,
        CONVERT(VARCHAR, ExtraField48, 4000) AS ExtraField48 ,
        CONVERT(VARCHAR, ExtraField49, 4000) AS ExtraField49 ,
        CONVERT(VARCHAR, ExtraField50, 4000) AS ExtraField50 ,
        rsk.FeedInternalId,
		fr.FeedTypeName
      , rsk.[Hazard Description]
      , rsk.[E-CommerceRatingMod]
      , rsk.[FormCodeDesc]
      , rsk.[Postal Code]
      , rsk.[Subdivision]
      , rsk.[TransactionEffectiveDate]
      , rsk.[TotalPremium]
      , rsk.[MinimumPremium]
      , rsk.[TransactionCode]
      , rsk.[TransactionReason]
      , rsk.[ReportingPeriod]
      , rsk.[InsuredName]
      , rsk.[PolicyExpirationDate]
      , rsk.[IsNewTemplate]
	  ,[WarningFlag]
      ,[WarningDesc]

FROM [EDW_PREPROD].[aorta].[UsRiskCrime] rsk
INNER JOIN [EDW_PREPROD].[aorta].[v_Feedrange] fr
	ON fr.FeedInternalId = rsk.FeedInternalId

--GO



