-- Database: Dashboard
-- Schema: dbo
-- Procedure: usp_UpdatePolicyAdjustments



CREATE proc dbo.usp_UpdatePolicyAdjustments
(
    @Period varchar(25),
	-- Add the parameters for the stored procedure here
	@xmlDoc text = null
)
AS

/*****************************************************************************
            **   Name:  [dbo].[usp_UpdatePolicyAdjustments]
            **   Desc:     update table admin.PolicyAdjustments by Period as an input parameter
            **   Tables:   admin.PolicyAdjustments 
            **               
            **
            **    Date:			Author:             Description:
            **    ----------    ------------        ---------------------------------------
            **    2013-03-27	Luan Huynh			update table admin.PolicyAdjustments
           
 ******************************************************************************/


BEGIN
declare @i int


exec sp_xml_preparedocument @i output, @xmlDoc

 --do a delete of existing period first
 delete admin.PolicyAdjustments where Period = @Period
 
 

INSERT INTO admin.PolicyAdjustments (AdjustmentReason, Period, Segment, Region,
	Office, BusinessType, LineOfBusiness, PolicyNumber, PremiumByPolicy, [State], InceptionDate,
	ExpiryDate, PolicyStatus, AssumedDirect, UsBusinessType,  SubLineOfBusiness, ProductGroup,
	ProductDepartment, SectionName, PolicyCoverage, BrokerGroup, [Broker], Assured, AssuredDBNumber,
	AssuredCountry, AssuredState, Underwriter, Reassured, Program, Renewal, PolicySource, 
	Industry, BrokerRegion, BrokerState)
	
	SELECT AdjustmentReason, Period, Segment, Region,
	Office, BusinessType, LineOfBusiness, PolicyNumber, PremiumByPolicy, [State], InceptionDate,
	ExpiryDate, PolicyStatus, AssumedDirect, UsBusinessType,  SubLineOfBusiness, ProductGroup,
	ProductDepartment, SectionName, PolicyCoverage, BrokerGroup, [Broker], Assured, AssuredDBNumber,
	AssuredCountry, AssuredState, Underwriter, Reassured, Program, Renewal, PolicySource, 
	Industry, BrokerRegion, BrokerState
	
	FROM OPENXML (@i, 'Root/PolicyAdjustments',2)
	WITH (AdjustmentReason varchar(200), Period varchar(25), Segment varchar(25) , Region varchar(25),
	Office varchar(25), BusinessType varchar(25), LineOfBusiness varchar(30), PolicyNumber varchar(50),
	 PremiumByPolicy  float, [State] varchar(15), InceptionDate date,
	ExpiryDate date, PolicyStatus varchar(100), AssumedDirect varchar(20), UsBusinessType varchar(25),
	  SubLineOfBusiness varchar(50), ProductGroup varchar(50), ProductDepartment varchar(50),
	   SectionName varchar(50), PolicyCoverage varchar(50), BrokerGroup varchar(75),
	    [Broker] varchar(100), Assured varchar(100), AssuredDBNumber varchar(30),
	AssuredCountry varchar(50), AssuredState varchar(50), Underwriter varchar(50), 
	Reassured varchar(50), Program varchar(30), Renewal varchar(10), PolicySource varchar(15), 
	Industry varchar(125), BrokerRegion varchar(50), BrokerState varchar(15)
	)

END



EXEC sp_xml_removedocument @i
