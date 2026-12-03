
CREATE VIEW [dbo].[lookup_tradecredit_withfx] as(
	select 
	PolicyNumber,ClassOfBusiness,ClassOfBusinessCode,TCLineOfBusiness,TCLineOfBusinessCode,Project,ProjectCode,RiskExpiry,CreditPeriod_Days,WaitingPeriod_Days,RatePerAnnum,WeightedAverageLife_Years,OriginalCurrency,LimitAmount,CountryOfSection,ObligorCode,ObligorName,ObligorCountry,ObligorLimit,ObligorLimitCurrencyCode,ObligorNAIC, ObligorType,GuarantorCode,GuarantorName,GuarantorCountry,GuarantorLimit,GuarantorLimitCurrencyCode,SectionCode,SectionDetailCode 
	,obligor_limit_fx_to_usd
	,guarantor_limit_fx_to_usd
	from 
	edw_preprod.dbo.LOOKUP_TRADECREDIT tc 
) 


