

IF object_ID(N'[dbo].[UpdatedListOfExplanationCodes]') IS NOT NULL 
           DROP PROCEDURE [dbo].[UpdatedListOfExplanationCodes]
GO

CREATE   PROCEDURE [dbo].[UpdatedListOfExplanationCodes]
AS 

SET NOCOUNT ON;

IF OBJECT_ID('tempdb..#RecordCount') IS NOT NULL
DROP TABLE #RecordCount
IF OBJECT_ID('View_All_Codes') IS NOT NULL
DROP TABLE View_All_Codes
IF OBJECT_ID('Time_Codes_act') IS NOT NULL
DROP TABLE Time_Codes_act
IF OBJECT_ID('Time_Codes_task') IS NOT NULL
DROP TABLE Time_Codes_task
IF OBJECT_ID('Expense_Codes_act') IS NOT NULL
DROP TABLE Expense_Codes_act
IF OBJECT_ID('Expense_Codes_task') IS NOT NULL
DROP TABLE Expense_Codes_task
IF OBJECT_ID('tempdb..#TimeOnly') IS NOT NULL
DROP TABLE #TimeOnly
IF OBJECT_ID('tempdb..#ExpenseOnly') IS NOT NULL
DROP TABLE #ExpenseOnly

BEGIN

CREATE TABLE [dbo].[Time_Codes_act]
(
[TimeActCode] varchar(500) null 
) ON [PRIMARY]
END

BEGIN

CREATE TABLE [dbo].[Time_Codes_task]
(
[TimeTaskCode] varchar(500) null 
) ON [PRIMARY]
END

BEGIN
CREATE TABLE [dbo].[Expense_Codes_act]
(
[ExpenseActCode] varchar(500) null 
) ON [PRIMARY]
END

BEGIN

CREATE TABLE [dbo].[Expense_Codes_task]
(
[ExpenseTaskCode] varchar(500) null 
) ON [PRIMARY]
END

SELECT * INTO View_All_Codes FROM [dbo].[zzzz_View_ListOfExplanationCodes] WHERE 0=1


ALTER TABLE View_All_Codes Add [UsedInTime]  [nvarchar] (MAX)  NULL, [UsedInExpense] [nvarchar] (MAX) NULL;

INSERT INTO View_All_Codes ([id],[Expense_Code],[Expense_Code_Name],[ActivityCodesStatus],[ActivityCodesStatus_Desc]
,[LastTransDate],[Categorization],[GLAccountNickName],[GLAccountAcctName],[Unit Price],[Group similar charges for invoice printing],[UsedInTime],[UsedInExpense])
select [id],[Expense_Code],[Expense_Code_Name],[ActivityCodesStatus],[ActivityCodesStatus_Desc]
,[LastTransDate],[Categorization],[GLAccountNickName],[GLAccountAcctName],[Unit Price],[Group similar charges for invoice printing],'' as [UsedInTime],'' as [UsedInExpense]
from [dbo].[zzzz_View_ListOfExplanationCodes]

--Time Codes Logic
INSERT INTO Time_Codes_act ([TimeActCode])
SELECT  distinct timeentryactivity from dbo.TimeEnt where timeentryactivity <> 0

INSERT INTO Time_Codes_task ([TimeTaskCode])
SELECT  distinct areaoflawid from dbo.TimeEnt where areaoflawid <> 0

SELECT * INTO #TimeOnly
FROM (SELECT DISTINCT [id],[Expense_Code] FROM View_All_Codes /*where [Categorization] IN ('Time Entries','All Entries')*/ ) AS TBL

DECLARE  @ExpCodeId int,@Expcode NVARCHAR(MAX)

DECLARE cursor_TimeCodes CURSOR FOR SELECT DISTINCT [id],[Expense_Code] FROM #TimeOnly;
 
OPEN cursor_TimeCodes;
 
FETCH NEXT FROM cursor_TimeCodes INTO @ExpCodeId,@Expcode;
 
WHILE @@FETCH_STATUS = 0
BEGIN

IF((select COUNT(1) from [dbo].[zzzz_View_ListOfExplanationCodes] M
where  [Categorization] IN ('Time Entries','All Entries')
and exists (select * from Time_Codes_act a where a.[TimeActCode]= M.[ID])
and M.id =@ExpCodeId )>=1)
BEGIN

UPDATE View_All_Codes
SET [UsedInTime]='Y'
WHERE [id] = @ExpCodeId
AND [Categorization] IN ('Time Entries','All Entries')

END
ELSE IF ((select COUNT(1) from [dbo].[zzzz_View_ListOfExplanationCodes] M
where  [Categorization] IN ('Time Entries(Task)')
and exists (select * from Time_Codes_task a where a.[TimeTaskCode]= M.[ID])
and M.id =@ExpCodeId )>=1)
BEGIN


UPDATE View_All_Codes
SET [UsedInTime]='Y'
WHERE [id] = @ExpCodeId
AND [Categorization] IN ('Time Entries(Task)')

END

FETCH NEXT FROM cursor_TimeCodes INTO @ExpCodeId,@Expcode;
END;
 
CLOSE cursor_TimeCodes;
 
DEALLOCATE cursor_TimeCodes;

--Expense Codes Logic

INSERT INTO Expense_Codes_act ([ExpenseActCode])
SELECT  distinct GBankAllocInfActivityID from dbo.GBAlloc where GBankAllocInfActivityID <> 0

INSERT INTO Expense_Codes_task ([ExpenseTaskCode])
SELECT  distinct GBankAllocInfTaskID from dbo.GBAlloc where GBankAllocInfTaskID <> 0

SELECT * INTO #ExpenseOnly
FROM (SELECT DISTINCT [id],[Expense_Code] FROM View_All_Codes /*where [Categorization] IN ('Time Entries','All Entries')*/ ) AS TBL


DECLARE  @ExpCodeIdExp int,@ExpcodeExp NVARCHAR(MAX)

DECLARE cursor_ExpenseCodes CURSOR FOR SELECT DISTINCT [id],[Expense_Code] FROM #ExpenseOnly;
 
OPEN cursor_ExpenseCodes;
 
FETCH NEXT FROM cursor_ExpenseCodes INTO @ExpCodeIdExp,@ExpcodeExp;
 
WHILE @@FETCH_STATUS = 0
BEGIN

IF((select COUNT(1) from [dbo].[zzzz_View_ListOfExplanationCodes] M
where  [Categorization] IN ('Expense Entries','All Entries')
and exists (select * from Expense_Codes_act a where a.[ExpenseActCode]= M.[ID])
and M.id =@ExpCodeIdExp )>=1)
BEGIN

UPDATE View_All_Codes
SET [UsedInExpense]='Y'
WHERE [id] = @ExpCodeIdExp
AND [Categorization] IN ('Expense Entries','All Entries')

END
ELSE IF ((select COUNT(1) from [dbo].[zzzz_View_ListOfExplanationCodes] M
where  [Categorization] IN ('Time Entries(Task)')
and exists (select * from Expense_Codes_task a where a.[ExpenseTaskCode]= M.[ID])
and M.id =@ExpCodeIdExp )>=1)
BEGIN


UPDATE View_All_Codes
SET [UsedInExpense]='Y'
WHERE [id] = @ExpCodeIdExp
AND [Categorization] IN ('Time Entries(Task)')

END

FETCH NEXT FROM cursor_ExpenseCodes INTO @ExpCodeIdExp,@ExpcodeExp;
END;
 
CLOSE cursor_ExpenseCodes;
 
DEALLOCATE cursor_ExpenseCodes;

--SELECT *
--FROM View_All_Codes


IF OBJECT_ID('tempdb..#RecordCount') IS NOT NULL
DROP TABLE #RecordCount
--IF OBJECT_ID('View_All_Codes') IS NOT NULL
--DROP TABLE View_All_Codes
IF OBJECT_ID('Time_Codes_act') IS NOT NULL
DROP TABLE Time_Codes_act
IF OBJECT_ID('Time_Codes_task') IS NOT NULL
DROP TABLE Time_Codes_task
IF OBJECT_ID('Expense_Codes_act') IS NOT NULL
DROP TABLE Expense_Codes_act
IF OBJECT_ID('Expense_Codes_task') IS NOT NULL
DROP TABLE Expense_Codes_task
IF OBJECT_ID('tempdb..#TimeOnly') IS NOT NULL
DROP TABLE #TimeOnly
IF OBJECT_ID('tempdb..#ExpenseOnly') IS NOT NULL
DROP TABLE #ExpenseOnly


GO


IF object_ID(N'[dbo].[15vAR_All_Invoices_WO_Writeoff_Detail_Per_Template]') IS NOT NULL 
           DROP PROCEDURE [dbo].[15vAR_All_Invoices_WO_Writeoff_Detail_Per_Template]
GO

CREATE   PROCEDURE [dbo].[15vAR_All_Invoices_WO_Writeoff_Detail_Per_Template]
AS
BEGIN
DECLARE @AllInvoices_Template AS TABLE ([MatterFile#]	 NVARCHAR(MAX) NULL,
[Invoice Date]	 NVARCHAR(MAX) NULL,
[Invoice#]	 NVARCHAR(MAX) NULL,
[Client Name]	 NVARCHAR(MAX) NULL,
[Matter Name]	 NVARCHAR(MAX) NULL,
[Time Keeper]	 NVARCHAR(MAX) NULL,
[Entry Type]	 NVARCHAR(MAX) NULL,
[Entry Date]	 NVARCHAR(MAX) NULL,
[ActivityCode]	 NVARCHAR(MAX) NULL,
[Task Code/Expense Code]	 NVARCHAR(MAX) NULL,
[Task Name/Expense Name]	 NVARCHAR(MAX) NULL,
[Description]	 NVARCHAR(MAX) NULL,
[Hours/Quantity]	DECIMAL(18,2) NULL,
[Rate/Price]	DECIMAL(18,2) NULL,
[Fees Owed]	DECIMAL(18,2) NULL,
[Cost Owed]	DECIMAL(18,2) NULL,
[Finance Charge]	DECIMAL(18,2) NULL,
[Fee Tax1]	DECIMAL(18,2) NULL,
[Cost Tax1]	DECIMAL(18,2) NULL,
[Fee Tax2]	DECIMAL(18,2) NULL,
[Cost Tax2]	DECIMAL(18,2) NULL,
[AR Balance]	DECIMAL(18,2) NULL,
[EntryID] float NULL)

IF OBJECT_ID('tempdb..#temp_viewData') IS NOT NULL    
    DROP TABLE #temp_viewData

SELECT *, (CASE WHEN [Type] LIKE '%GST%' THEN 'GST' ELSE LEFT([Type],CHARINDEX(' ', [Type] + ' ')) END) AS NewType, LEFT([Type],CHARINDEX(' ', [Type] + ' ')) AS NewSubType
INTO #temp_viewData
FROM [37_All_InvoiceBreakdown] 
WHERE [Type] NOT LIKE '%writeoff%' AND Amount<>0

DECLARE @matterfilenumber NVARCHAR(MAX), @invoicenumber NVARCHAR(MAX), @entryid float, @type nvarchar(20), @newtype nvarchar(20), @newsubtype nvarchar(20), @amount float,
@enrtyIdtoupdate float

DECLARE cursor_ARTemplate CURSOR FOR 
SELECT [MatterFile#], [Invoice#], EntryID, [Type], NewType, NewSubType, Amount FROM #temp_viewData ORDER BY [Type]
 
OPEN cursor_ARTemplate;
 
FETCH NEXT FROM cursor_ARTemplate INTO @matterfilenumber, @invoicenumber, @entryid, @type, @newtype, @newsubtype, @amount;
 
WHILE @@FETCH_STATUS = 0
BEGIN

IF (@newtype='GST')
BEGIN

SELECT @enrtyIdtoupdate=EntryID FROM @AllInvoices_Template WHERE MatterFile# = @matterfilenumber AND Invoice# = @invoicenumber AND [Entry Type] = @newsubtype ORDER BY [AR Balance] DESC

IF(@enrtyIdtoupdate IS NOT NULL)
BEGIN

UPDATE @AllInvoices_Template
SET [Fee Tax1] = ISNULL([Fee Tax1],0) + (CASE WHEN @newsubtype='Time' THEN ISNULL(@amount,0) ELSE 0 END)
, [Cost Tax1] = ISNULL([Cost Tax1],0) + (CASE WHEN @newsubtype='Expense' THEN ISNULL(@amount,0) ELSE 0 END)
, [AR Balance] = ISNULL([AR Balance],0) + ISNULL(@amount,0)
WHERE EntryID = @enrtyIdtoupdate

END
ELSE
BEGIN

INSERT INTO @AllInvoices_Template ([MatterFile#],	[Invoice Date],	[Invoice#],	[Client Name], [Matter Name], [Time Keeper], [Entry Type], [Entry Date], [ActivityCode], [Task Code/Expense Code]
		, [Task Name/Expense Name], [Description], [Hours/Quantity], [Rate/Price], [Fees Owed], [Cost Owed], [Finance Charge], [Fee Tax1], [Cost Tax1], [Fee Tax2], [Cost Tax2], [AR Balance], EntryID)
	SELECT ai.MatterFile#, ai.InvoiceDate, ai.Invoice#, (CASE WHEN ISNULL(matter.LastName,'')<>'' THEN matter.LastName + ', ' ELSE '' END) + matter.FirstName, matter.MatterName
	, ai.LawyerName, ai.[Type], ai.EntryDate, '', '', '', ai.Description, ai.[Hours/Quantity], ai.[Rate/Price]
	, ISNULL((CASE WHEN @newtype='Time' THEN ai.Amount ELSE 0 END),0), ISNULL((CASE WHEN @newtype='Expense' THEN ai.Amount ELSE 0 END),0), 0
	, ISNULL((CASE WHEN @newtype='GST' AND @newsubtype='Time' THEN ai.Amount ELSE 0 END),0), ISNULL((CASE WHEN @newtype='GST' AND @newsubtype='Expense' THEN ai.Amount ELSE 0 END),0)
	, 0, 0, ISNULL(ai.Amount,0), ai.EntryID
	FROM  #temp_viewData AS ai
	LEFT OUTER JOIN [02_Matter] AS matter ON matter.MatterID = ai.[Matter-Key]
	WHERE ai.MatterFile# = @matterfilenumber
	AND ai.Invoice# = @invoicenumber
	AND ai.EntryID = @entryid

END

END
ELSE
BEGIN

INSERT INTO @AllInvoices_Template ([MatterFile#],	[Invoice Date],	[Invoice#],	[Client Name], [Matter Name], [Time Keeper], [Entry Type], [Entry Date], [ActivityCode], [Task Code/Expense Code]
		, [Task Name/Expense Name], [Description], [Hours/Quantity], [Rate/Price], [Fees Owed], [Cost Owed], [Finance Charge], [Fee Tax1], [Cost Tax1], [Fee Tax2], [Cost Tax2], [AR Balance], EntryID)
	SELECT ai.MatterFile#, ai.InvoiceDate, ai.Invoice#, (CASE WHEN ISNULL(matter.LastName,'')<>'' THEN matter.LastName + ', ' ELSE '' END) + matter.FirstName, matter.MatterName
	, ai.LawyerName, ai.[Type], ai.EntryDate, '', '', '', ai.Description, ai.[Hours/Quantity], ai.[Rate/Price]
	, ISNULL((CASE WHEN @newtype='Time' THEN ai.Amount ELSE 0 END),0), ISNULL((CASE WHEN @newtype='Expense' THEN ai.Amount ELSE 0 END),0), 0
	, 0, 0, 0, 0, ISNULL(ai.Amount,0), ai.EntryID
	FROM  #temp_viewData AS ai
	LEFT OUTER JOIN [02_Matter] AS matter ON matter.MatterID = ai.[Matter-Key]
	WHERE ai.MatterFile# = @matterfilenumber
	AND ai.Invoice# = @invoicenumber
	AND ai.EntryID = @entryid

END

SET @enrtyIdtoupdate = NULL;
FETCH NEXT FROM cursor_ARTemplate INTO @matterfilenumber, @invoicenumber, @entryid, @type, @newtype, @newsubtype, @amount;
END;
 
CLOSE cursor_ARTemplate;
 
DEALLOCATE cursor_ARTemplate;


SELECT * FROM @AllInvoices_Template

IF OBJECT_ID('tempdb..#temp_viewData') IS NOT NULL    
    DROP TABLE #temp_viewData
END

GO


IF object_ID(N'[dbo].[SP_16_4_Static_Hard Cost Discrepancy Breakdown]') IS NOT NULL 
           DROP PROCEDURE [dbo].[SP_16_4_Static_Hard Cost Discrepancy Breakdown]
GO

CREATE   PROCEDURE [SP_16_4_Static_Hard Cost Discrepancy Breakdown]
AS
BEGIN
    SET NOCOUNT ON;

    IF OBJECT_ID('tempdb..#CutoffDate') IS NOT NULL
    DROP TABLE #CutoffDate;

SELECT '12-31-2025' AS CutoffDate
INTO #CutoffDate;

IF OBJECT_ID('tempdb..#HC') IS NOT NULL
    DROP TABLE #HC;

SELECT
    HC.[Hard Cost Identifier] AS HardCostID,
    HC.[Expense Amount] AS ExpenseAmount,
    HC.APInvoiceInvNumr,
    HC.[Bank COA #] AS BankCOA
INTO #HC
FROM [16_3_All_HardCost_Verify] HC
WHERE CONVERT(date, HC.[Expense Date]) <= (SELECT CutoffDate FROM #CutoffDate);

IF OBJECT_ID('tempdb..#SC') IS NOT NULL
    DROP TABLE #SC;

SELECT DISTINCT
    [Expense-Key] AS ExpenseKey
INTO #SC
FROM [16_1_SoftCost_EXP];

IF OBJECT_ID('tempdb..#HCE_KEYS') IS NOT NULL
    DROP TABLE #HCE_KEYS;

SELECT DISTINCT
    [Hard Cost Identifier] AS HardCostID
INTO #HCE_KEYS
FROM [16_2_HardCost_EXP];

IF OBJECT_ID('tempdb..#AP_KEYS') IS NOT NULL
    DROP TABLE #AP_KEYS;

SELECT DISTINCT
    [Hard Cost Identifier1] AS HardCostID
INTO #AP_KEYS
FROM [18_AP_Invoices];

IF OBJECT_ID('tempdb..#NEGATIVE_HC') IS NOT NULL
    DROP TABLE #NEGATIVE_HC;

SELECT SUM(H.ExpenseAmount) AS Amount
INTO #NEGATIVE_HC
FROM #HC H
WHERE H.ExpenseAmount < 0
  AND EXISTS (
      SELECT 1
      FROM #SC S
      WHERE S.ExpenseKey = H.HardCostID
  );

IF OBJECT_ID('tempdb..#PAID_AP_HC') IS NOT NULL
    DROP TABLE #PAID_AP_HC;

SELECT SUM(H.ExpenseAmount) AS Amount
INTO #PAID_AP_HC
FROM #HC H
WHERE H.ExpenseAmount > 0
  AND H.APInvoiceInvNumr IS NOT NULL
  AND H.BankCOA IS NULL
  AND EXISTS (
      SELECT 1
      FROM #SC S
      WHERE S.ExpenseKey = H.HardCostID
  );

IF OBJECT_ID('tempdb..#NO_BANK_HC') IS NOT NULL
    DROP TABLE #NO_BANK_HC;

SELECT SUM(H.ExpenseAmount) AS Amount
INTO #NO_BANK_HC
FROM #HC H
WHERE H.ExpenseAmount > 0
  AND H.APInvoiceInvNumr IS NULL
  AND H.BankCOA IS NULL
  AND EXISTS (
      SELECT 1
      FROM #SC S
      WHERE S.ExpenseKey = H.HardCostID
  );

IF OBJECT_ID('tempdb..#SETOFF') IS NOT NULL
    DROP TABLE #SETOFF;

SELECT SUM(H.ExpenseAmount) AS Amount
INTO #SETOFF
FROM #HC H
WHERE NOT EXISTS (
          SELECT 1
          FROM #SC S
          WHERE S.ExpenseKey = H.HardCostID
      )
  AND NOT EXISTS (
          SELECT 1
          FROM #HCE_KEYS H2
          WHERE H2.HardCostID = H.HardCostID
      )
  AND NOT EXISTS (
          SELECT 1
          FROM #AP_KEYS A
          WHERE A.HardCostID = H.HardCostID
      );

IF OBJECT_ID('tempdb..#HC_EXP_TOTAL') IS NOT NULL
    DROP TABLE #HC_EXP_TOTAL;

SELECT SUM(HCE.[Expense Amount]) AS Amount
INTO #HC_EXP_TOTAL
FROM [16_2_HardCost_EXP] HCE
WHERE CONVERT(date, HCE.[Expense Date]) <= (SELECT CutoffDate FROM #CutoffDate);

IF OBJECT_ID('tempdb..#AP_TOTAL') IS NOT NULL
    DROP TABLE #AP_TOTAL;

SELECT SUM(AP.[Expense Amount]) AS Amount
INTO #AP_TOTAL
FROM [18_AP_Invoices] AP
WHERE CONVERT(date, AP.[Expense Date]) <= (SELECT CutoffDate FROM #CutoffDate);

IF OBJECT_ID('tempdb..#HC_TOTAL') IS NOT NULL
    DROP TABLE #HC_TOTAL;

SELECT SUM(H.ExpenseAmount) AS Amount
INTO #HC_TOTAL
FROM #HC H;


SELECT CONCAT('Breakdown of SQL View (16_3_All_HardCost_Verify) - cut-off date: ', CONVERT(varchar(10), (SELECT CutoffDate FROM #CutoffDate), 120)) AS [Description], '' AS [Amount]
UNION ALL
SELECT '1. Negative unbilled Hard cost.', CONVERT(varchar(50), ISNULL((SELECT Amount FROM #NEGATIVE_HC),0))
UNION ALL
SELECT '2. Unbilled Hard cost related to Paid AP prior to cut-off.', CONVERT(varchar(50), ISNULL((SELECT Amount FROM #PAID_AP_HC),0))
UNION ALL
SELECT '3. Unbilled Hard cost payments which are not found in the Operating Bank in PCLaw.', CONVERT(varchar(50), ISNULL((SELECT Amount FROM #NO_BANK_HC),0))
UNION ALL
SELECT '4. Set-off Entries having zero balance at Matter level (Between Hard Cost & Soft Cost). ', CONVERT(varchar(50), ISNULL((SELECT Amount FROM #SETOFF),0))
UNION ALL
SELECT 'Cross Verification of Amount', ''
UNION ALL
SELECT '5. Hard Cost Entries in view "16_2_HardCost_EXP". ', CONVERT(varchar(50), ISNULL((SELECT Amount FROM #HC_EXP_TOTAL),0))
UNION ALL
SELECT '6. Hard Cost Entries in view "18_AP_Invoices". ', CONVERT(varchar(50), ISNULL((SELECT Amount FROM #AP_TOTAL),0))
UNION ALL
SELECT '7. Total (Point #1 to Point #6)',
       CONVERT(varchar(50),
           ISNULL((SELECT Amount FROM #NEGATIVE_HC),0) +
           ISNULL((SELECT Amount FROM #PAID_AP_HC),0) +
           ISNULL((SELECT Amount FROM #NO_BANK_HC),0) +
           ISNULL((SELECT Amount FROM #SETOFF),0) +
           ISNULL((SELECT Amount FROM #HC_EXP_TOTAL),0) +
           ISNULL((SELECT Amount FROM #AP_TOTAL),0)
       )
UNION ALL
SELECT '8. Hard Cost Entries in view (16_3_All_HardCost_Verify)',
       CONVERT(varchar(50), ISNULL((SELECT Amount FROM #HC_TOTAL),0))
UNION ALL
SELECT '9. Difference (Point #7-Point #8)',
       CONVERT(varchar(50),
           (
           ISNULL((SELECT Amount FROM #NEGATIVE_HC),0) +
           ISNULL((SELECT Amount FROM #PAID_AP_HC),0) +
           ISNULL((SELECT Amount FROM #NO_BANK_HC),0) +
           ISNULL((SELECT Amount FROM #SETOFF),0) +
           ISNULL((SELECT Amount FROM #HC_EXP_TOTAL),0) +
           ISNULL((SELECT Amount FROM #AP_TOTAL),0)
           )
           - ISNULL((SELECT Amount FROM #HC_TOTAL),0)
       );

DROP TABLE #HC_TOTAL;
DROP TABLE #AP_TOTAL;
DROP TABLE #HC_EXP_TOTAL;
DROP TABLE #SETOFF;
DROP TABLE #NO_BANK_HC;
DROP TABLE #PAID_AP_HC;
DROP TABLE #NEGATIVE_HC;
DROP TABLE #AP_KEYS;
DROP TABLE #HCE_KEYS;
DROP TABLE #SC;
DROP TABLE #HC;
    DROP TABLE #CutoffDate;
END;
GO


IF object_ID(N'[dbo].[006_TransCode]') IS NOT NULL 
           DROP VIEW [dbo].[006_TransCode]
GO

-- 006_TransCode
CREATE   VIEW dbo.[006_TransCode] AS
SELECT * FROM dbo.vw_Adapter_TransCode;

GO


IF object_ID(N'[dbo].[Zzzz_15vAR_All_InvoiceBreakupWithDescription_WithTaxes]') IS NOT NULL 
           DROP VIEW [dbo].[Zzzz_15vAR_All_InvoiceBreakupWithDescription_WithTaxes]
GO

CREATE   VIEW [dbo].[Zzzz_15vAR_All_InvoiceBreakupWithDescription_WithTaxes]
AS
with cte_HighFeesEntryid
as(
SELECT *
FROM
(SELECT ROW_NUMBER() OVER (PARTITION BY Timeentryinvid ORDER BY timeentryamount desc,ENTRYID DESC) AS SN
,entryid
,Timeentryinvid
from dbo.TimeEnt 
left outer join TranIDX ON dbo.TimeEnt.EntryID = TranIDX.TranIndexSequenceID
where TranIndexEntryType IN (1,2,3,200,300) --and Timeentryinvid='203260'
AND dbo.TranIDX.TranIndexStatus = 0
AND TimeEnt.TimeEntryInvID<>0
)AS info
WHERE info.SN = 1
),
 cte_Fees_taxes 
as(
select l.Timeentryinvid,cte_HighFeesEntryid.EntryID
,sum(l.timeentryamount) as GST
,0 as STax
from dbo.TimeEnt l
left outer join TranIDX ON l.EntryID = TranIDX.TranIndexSequenceID
left outer join cte_HighFeesEntryid on cte_HighFeesEntryid.Timeentryinvid=l.Timeentryinvid
where TranIndexEntryType IN (301,400) 
group by l.Timeentryinvid,cte_HighFeesEntryid.EntryID
union all
select l.Timeentryinvid,cte_HighFeesEntryid.EntryID
,0 as GST
,sum(l.timeentryamount) as STax
from dbo.TimeEnt l
left outer join TranIDX ON l.EntryID = TranIDX.TranIndexSequenceID
left outer join cte_HighFeesEntryid on cte_HighFeesEntryid.Timeentryinvid=l.Timeentryinvid
where TranIndexEntryType IN (302,401) 
group by l.Timeentryinvid,cte_HighFeesEntryid.EntryID
),
cte_HighCostEntryid
as(
SELECT *
FROM
(SELECT ROW_NUMBER() OVER (PARTITION BY GBankAllocInfInvID ORDER BY GBankAllocInfAmount desc,GBankAllocInfAllocID DESC) AS SN
,GBankAllocInfAllocID
,GBankAllocInfInvID
--,timeentryamount
FROM GBAlloc
INNER JOIN dbo.TranIDX ON dbo.TranIDX.TranIndexSequenceID = dbo.GBAlloc.GBankAllocInfAllocID
where GBankAllocInfEntryType IN (1400,1600,1650,6500,2000,2001) --and GBankAllocInfInvID='203260'
AND GBankAllocInfStatus=0
AND GBankAllocInfInvNumber<>0
)AS info
WHERE info.SN = 1
),
 cte_cost_taxes 
as(
select l.GBankAllocInfInvID,cte_HighCostEntryid.GBankAllocInfAllocID
,sum(l.GBankAllocInfAmount) as GST
,0 as STax
FROM GBAlloc l
INNER JOIN dbo.TranIDX ON dbo.TranIDX.TranIndexSequenceID = l.GBankAllocInfAllocID
left outer join cte_HighCostEntryid on cte_HighCostEntryid.GBankAllocInfInvID=l.GBankAllocInfInvID
where GBankAllocInfEntryType=1700 --and l.GBankAllocInfInvID='203260'
group by l.GBankAllocInfInvID,cte_HighCostEntryid.GBankAllocInfAllocID
union all
select l.GBankAllocInfInvID,cte_HighCostEntryid.GBankAllocInfAllocID
,0 as GST
,sum(l.GBankAllocInfAmount) as STax
FROM GBAlloc l
INNER JOIN dbo.TranIDX ON dbo.TranIDX.TranIndexSequenceID = l.GBankAllocInfAllocID
left outer join cte_HighCostEntryid on cte_HighCostEntryid.GBankAllocInfInvID=l.GBankAllocInfInvID
where GBankAllocInfEntryType=1701 --and l.GBankAllocInfInvID='203260'
group by l.GBankAllocInfInvID,cte_HighCostEntryid.GBankAllocInfAllocID
)
SELECT (CASE WHEN TranIDX.TranIndexEntryType IN (1,2,3,200,300) THEN 'Time' 
			 --WHEN TranIDX.TranIndexEntryType IN (301,400) THEN 'Time GST'
			 --WHEN TranIDX.TranIndexEntryType IN (302,401) THEN 'Time STax'
			 WHEN TranIDX.TranIndexEntryType IN (998,999) THEN 'Time Writeoff'
			 WHEN TranIDX.TranIndexEntryType=803 THEN 'Time GST Writeoff'
			 WHEN TranIDX.TranIndexEntryType=801 THEN 'Time STax Writeoff'
END) AS [Type]
, '' AS [Hard/Soft]
, TimeEnt.EntryID
, TimeEnt.LawyerID
, LawInf.LawInfLawyerName AS LawyerName
, TimeEnt.MatterID AS [Matter-Key]
, MattInf.MatterInfoMatterNum AS [MatterFile#]
, TimeEnt.TimeEntryInvID AS InvoiceID
, TimeEnt.TimeEntryInvNumber AS [Invoice#]
, TimeEnt.TimeEntryDate AS EntryDate
--, TimeEnt.TimeEntryInvDate AS InvoiceDate
, ISNULL(ARInv.ARInvoiceDate,TimeEnt.TimeEntryInvDate) AS InvoiceDate
, CONVERT(DECIMAL(18,2),TimeEnt.TimeEntryAmount) AS Amount
, ISNULL(CONVERT(DECIMAL(18,2),cte_Fees_taxes.GST),0) AS Fees_GST
, ISNULL(CONVERT(DECIMAL(18,2),cte_Fees_taxes.STax),0) AS Fees_STax
, 0 AS Cost_GST
, 0 AS Cost_STax
, (CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(TimeEnt.TimeEntryExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),TimeEnt.TimeEntryExplanation)) ELSE ISNULL(TimeEnt.TimeEntryExplanation, ActCode.ActivityCodesName) END) AS [Description]
, ISNULL(dbo.ActCode.ActivityCodesNickname, N'') AS ActivityCode
, ISNULL(dbo.TaskList.TaskListNickName, N'') AS TaskListCode
, CONVERT(DECIMAL(18, 2),CASE WHEN (TaskList.TaskListCategory = 1) AND (LEN(TimeEnt.TimeEntryActualHours) <> 10) THEN CAST(TimeEnt.TimeEntryActualHours / 3600.0 AS decimal(18, 6)) ELSE 0 END) AS [Hours/Quantity]
, CONVERT(DECIMAL(18, 2),TimeEnt.TimeEntryActualRate) AS [Rate/Price]
, TimeEnt.TimeEntryHoldFlag AS HoldFlag
--, dbo.TaskList.TaskListCategory AS TaskListCategory_Code
--  , (CASE WHEN dbo.TaskList.TaskListCategory = 1 THEN 'Billable'
--		WHEN dbo.TaskList.TaskListCategory = 1000 THEN 'Write Up/Down'
--		WHEN dbo.TaskList.TaskListCategory = 2000 THEN 'Non-Billable'
--		WHEN dbo.TaskList.TaskListCategory = 3000 THEN 'No Charge' ELSE CONVERT(NVARCHAR(MAX),dbo.TaskList.TaskListCategory) END) AS TaskListCategory
, ISNULL(dbo.ActCode.ActivityCodesName, N'') AS ActivityCodesName
, ISNULL(dbo.TaskList.TaskListName, N'') AS TaskListName
, CONVERT(NVARCHAR(500),'') AS Type_Of_TransactionLevy
FROM TimeEnt
INNER JOIN TranIDX ON dbo.TimeEnt.EntryID = TranIDX.TranIndexSequenceID
INNER JOIN MattInf ON TimeEnt.MatterID = MattInf.MatterID
INNER JOIN ARInv ON TimeEnt.TimeEntryInvID = ARInv.InvoiceID
LEFT OUTER JOIN LawInf ON LawInf.LawyerID = TimeEnt.LawyerID
LEFT OUTER JOIN ActCode ON TimeEnt.TimeEntryActivity = ActCode.ActivityCodesID
LEFT OUTER JOIN TaskList ON TimeEnt.AreaOfLawID = TaskList.TaskListID
left outer join cte_Fees_taxes on cte_Fees_taxes.EntryID=dbo.TimeEnt.EntryID

WHERE 0=0
AND dbo.TranIDX.TranIndexStatus = 0
AND TimeEnt.TimeEntryInvID<>0
AND TranIDX.TranIndexEntryType IN (1,2,3,200,300,998,999,803,801)
--and TimeEnt.Timeentryinvid='203260'

UNION ALL

SELECT (CASE WHEN GBankAllocInfEntryType IN (1400,1600,1650,6500,2000,2001) THEN 'Expense' --- 2000,2001 are For Transaction Levy Records
			 --WHEN GBankAllocInfEntryType=1700 THEN 'Expense GST' 
			-- WHEN GBankAllocInfEntryType=1701 THEN 'Expense STax' 
			 WHEN GBankAllocInfEntryType IN (1898,1899) THEN 'Expense Writeoff'
			 WHEN GBankAllocInfEntryType=1803 THEN 'Expense GST Writeoff' 
			 WHEN GBankAllocInfEntryType IN (1801,1802) THEN 'Expense STax Writeoff' 
			 WHEN GBankAllocInfEntryType=2002 THEN 'Expense Admin Fee' END
		) AS [Type]
, CASE WHEN (GBankAllocInfEntryType = 1600) THEN 'Soft' ELSE 'Hard' END AS [Hard/Soft]
, GBAlloc.GBankAllocInfAllocID AS EntryID
, '' AS LawyerID
, '' AS LawyerName
, GBAlloc.MatterID AS [Matter-Key]
, MattInf.MatterInfoMatterNum AS [MatterFile#]
, GBAlloc.GBankAllocInfInvID AS InvoiceID
, GBAlloc.GBankAllocInfInvNumber AS [Invoice#]
, TranIDX.TranIndexDate AS EntryDate
, ISNULL(ARInv.ARInvoiceDate,GBAlloc.GBankAllocInfInvDate) AS InvoiceDate
, CONVERT(DECIMAL(18,2),GBAlloc.GBankAllocInfAmount) AS Amount
, 0 AS Fees_GST
, 0 AS Fees_STax
, ISNULL(CONVERT(DECIMAL(18,2),cte_cost_taxes.GST),0) AS Cost_GST
, ISNULL(CONVERT(DECIMAL(18,2),cte_cost_taxes.STax),0) AS Cost_STax
, (CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(GBAlloc.GBankAllocInfExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),GBAlloc.GBankAllocInfExplanation)) ELSE ISNULL(GBAlloc.GBankAllocInfExplanation, ActCode.ActivityCodesName) END) AS [Description]
, ISNULL(dbo.ActCode.ActivityCodesNickname, N'') AS ActivityCode
, '' AS TaskListCode
, CONVERT(DECIMAL(18,2),CASE WHEN (GBAlloc.GBankAllocInfQuantity = 0) THEN 1 ELSE GBAlloc.GBankAllocInfQuantity END) AS [Hours/Quantity]
, CONVERT(DECIMAL(18,2),CASE WHEN (GBAlloc.GBankAllocInfRate = 0) THEN GBAlloc.GBankAllocInfAmount ELSE GBAlloc.GBankAllocInfRate END) AS [Rate/Price]
, GBAlloc.GBankAllocInfHoldFlag AS HoldFlag
, ISNULL(dbo.ActCode.ActivityCodesName, N'') AS ActivityCodesName
, '' AS TaskListName
, CONVERT(NVARCHAR(500),ISNULL((CASE WHEN GBankAllocInfEntryType=2000 THEN 'Real Estate' WHEN GBankAllocInfEntryType=2001 THEN 'Civil Litigation' END),'')) AS Type_Of_TransactionLevy
FROM GBAlloc
INNER JOIN dbo.TranIDX ON dbo.TranIDX.TranIndexSequenceID = dbo.GBAlloc.GBankAllocInfAllocID
INNER JOIN MattInf ON GBAlloc.MatterID = MattInf.MatterID
INNER JOIN ARInv ON GBAlloc.GBankAllocInfInvID = ARInv.InvoiceID
LEFT OUTER JOIN ActCode ON GBAlloc.GBankAllocInfActivityID = ActCode.ActivityCodesID
left outer join cte_cost_taxes on cte_cost_taxes.GBankAllocInfAllocID=dbo.GBAlloc.GBankAllocInfAllocID

WHERE 0=0
AND GBankAllocInfStatus=0
AND GBankAllocInfInvNumber<>0
AND GBankAllocInfEntryType IN (1400,1600,1650,6500,2000,2001,2002,1898,1899,1803,1801,1802)
--and GBAlloc.GBankAllocInfInvID='203260'



GO


IF object_ID(N'[dbo].[007_TaskCode]') IS NOT NULL 
           DROP VIEW [dbo].[007_TaskCode]
GO

-- 007_TaskCode
CREATE   VIEW dbo.[007_TaskCode] AS
SELECT * FROM dbo.vw_Adapter_TaskCode;

GO


IF object_ID(N'[dbo].[Zzzz_v0000_View_TaskCodes_Used_In_Matter]') IS NOT NULL 
           DROP VIEW [dbo].[Zzzz_v0000_View_TaskCodes_Used_In_Matter]
GO

CREATE   VIEW [dbo].[Zzzz_v0000_View_TaskCodes_Used_In_Matter]
AS
SELECT DISTINCT Mattinf.MatterID AS Matter_Key
,  (CASE
    WHEN LTRIM(RTRIM(MattInf.MatterInfoMatterNum)) LIKE '%[__]%' THEN LEFT(MattInf.MatterInfoMatterNum, CHARINDEX('_', MattInf.MatterInfoMatterNum) - 1)
    WHEN LTRIM(RTRIM(MattInf.MatterInfoMatterNum))
      LIKE '% %' THEN LEFT(MattInf.MatterInfoMatterNum, CHARINDEX(' ', MattInf.MatterInfoMatterNum) - 1)
    ELSE LTRIM(RTRIM(MattInf.MatterInfoMatterNum))
  END) AS Matter_File_Number,
  ISNULL(LTRIM(RTRIM(dbo.TaskList.TaskListNickName)), N'')  AS Task_Code,
  ISNULL(LTRIM(RTRIM(dbo.TaskList.TaskListName)), N'') AS Task_Code_Name,
  dbo.TaskList.TaskListStatus AS Task_Code_Status,
  (CASE TASKLISTStatus
    WHEN 0 THEN 'Active'
    WHEN 1 THEN 'Inactive'
    WHEN 2 THEN 'Archived'
  END) AS Task_Code_Status_Desc,
  LTRIM(RTRIM(dbo.AreaLaw.AreaOfLawNickName)) AS AreaOfLawNickName,
  LTRIM(RTRIM(dbo.AreaLaw.AreaOfLawName)) AS AreaOfLawName
FROM dbo.AreaLaw
INNER JOIN dbo.TaskList
  ON dbo.AreaLaw.AreaOfLawID = dbo.TaskList.TaskListArea
INNER JOIN dbo.MattInf
INNER JOIN dbo.MattBill
  ON dbo.MattBill.MatterBillSettingsSeqID = dbo.MattInf.MatterInfoSpareLong2
  AND ISNULL(dbo.MattBill.MatterBillSettingsTBBTypeOfLawID, 0) <> 0
  ON dbo.AreaLaw.AreaOfLawID = dbo.MattBill.MatterBillSettingsTBBTypeOfLawID

GO


IF object_ID(N'[dbo].[008_ClientRate]') IS NOT NULL 
           DROP VIEW [dbo].[008_ClientRate]
GO

-- 008_ClientRate
CREATE   VIEW dbo.[008_ClientRate] AS
SELECT * FROM dbo.vw_Adapter_ClientRate;

GO


IF object_ID(N'[dbo].[Zzzz_v01vContact_WithAttention]') IS NOT NULL 
           DROP VIEW [dbo].[Zzzz_v01vContact_WithAttention]
GO

CREATE   VIEW [dbo].[Zzzz_v01vContact_WithAttention]
AS
SELECT TOP (100) PERCENT CASE WHEN (CASE WHEN (ISNULL(dbo.ClntInf.ClientInfoClientNum, '') > '') THEN 'Client' ELSE ISNULL(RTRIM(LTRIM(CtctType.CtctTypeDescription)), '') END = '') 
 THEN 'Other' ELSE CASE WHEN (ISNULL(dbo.ClntInf.ClientInfoClientNum, '') > '') THEN 'Client' ELSE ISNULL(RTRIM(LTRIM(CtctType.CtctTypeDescription)), '') END END AS [Contact Type], 
 CASE WHEN (isnull(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoFirst)), '') = '') THEN isnull(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoLastName)), '') 
 ELSE dbo.ADDRINF.AddressInfoFirst END + ISNULL(CASE WHEN (CASE WHEN (isnull(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoFirst)), '') = '') THEN isnull(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoLastName)), '') 
 ELSE dbo.ADDRINF.AddressInfoFirst END = '') THEN ISNULL(RTRIM(LTRIM(dbo.AddrInf.AddressInfoCompany)), '') END, '') AS [First Name]
 
 , CASE WHEN (isnull(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoFirst)), '') = '')
 THEN '' ELSE RTRIM(LTRIM(dbo.ADDRINF.AddressInfoLastName)) END AS [Last Name]
 , ISNULL(RTRIM(LTRIM(dbo.AddrInf.AddressInfoAttLast)), '') AS AddressInfoAttLast
 --, ISNULL(RTRIM(LTRIM(dbo.Contact.ContactFirmName)), '') AS Company
 ,ISNULL(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoCompany)),dbo.Contact.ContactFirmName ) AS [Company (Entity)]
 ,ISNULL(dbo.ClntInf.ClientInfoClientNum, '') AS [Client Number]
 , ISNULL(RTRIM(LTRIM(dbo.AddrInf.AddressInfoBusPhone)), '') AS [Work Phone]
 , ISNULL(RTRIM(LTRIM(dbo.AddrInf.AddressInfoCellPhone)), '') AS CellPhone, 
 ISNULL(RTRIM(LTRIM(dbo.AddrInf.AddressInfoInternetAddr)), '') AS [Email Address]
 , ISNULL(RTRIM(LTRIM(dbo.AddrInf.AddressInfoAddrLine1)), '') AS Address1, 
 ISNULL(RTRIM(LTRIM(dbo.AddrInf.AddressInfoAddrLine2)), '') AS Address2
 , ISNULL(RTRIM(LTRIM(dbo.AddrInf.AddressInfoCity)), '') AS City
 , ISNULL(RTRIM(LTRIM(dbo.AddrInf.AddressInfoProv)), '') AS State, 
 ISNULL(RTRIM(LTRIM(dbo.AddrInf.AddressInfoCode)), '') AS Zip
 , ISNULL(RTRIM(LTRIM(dbo.AddrInf.AddressInfoCountry)), '') AS Country
 , ISNULL(RTRIM(LTRIM(dbo.Contact.ContactNotes)), '') AS Notes, 
 dbo.Contact.ContactID AS Identifier
 , CASE WHEN (dbo.AddrInf.AddressInfoCompany > '') AND (dbo.ADDRINF.AddressInfoFirst <> dbo.AddrInf.AddressInfoCompany) AND (dbo.ADDRINF.AddressInfoFirst > '') 
 THEN isnull(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoLastName)), ' ') + ', ' + isnull(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoFirst)), '') + ' -' + isnull(RTRIM(LTRIM(dbo.AddrInf.AddressInfoCompany)), '') ELSE '' END AS [Display-Name], 
 ISNULL(RTRIM(LTRIM(dbo.AddrInf.AddressInfoHomePhone)), '') AS [Home-Phone]
 , ISNULL(RTRIM(LTRIM(dbo.AddrInf.AddressInfoFaxPhone)), '') AS Fax
 , isnull(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoMiddle)), '') AS MiddleName
FROM dbo.ClntInf RIGHT OUTER JOIN
 dbo.Person ON dbo.ClntInf.PersonID = dbo.Person.PersonInfoID RIGHT OUTER JOIN
 dbo.Contact ON dbo.Person.PersonInfoID = dbo.Contact.PersonID LEFT OUTER JOIN
 dbo.CtctType AS CtctType ON dbo.Contact.ContactMainContactType = CtctType.TypeID LEFT OUTER JOIN
 dbo.AddrInf ON dbo.Person.PersonInfoMainAddressID = dbo.AddrInf.AddressID
WHERE (dbo.Contact.ContactID IS NOT NULL)


GO


IF object_ID(N'[dbo].[009_ClientCustomField]') IS NOT NULL 
           DROP VIEW [dbo].[009_ClientCustomField]
GO

-- 009_ClientCustomField
CREATE   VIEW dbo.[009_ClientCustomField] AS
SELECT * FROM dbo.vw_Adapter_ClientCustomField;

GO


IF object_ID(N'[dbo].[Zzzz_v02vMatter_CustomFields]') IS NOT NULL 
           DROP VIEW [dbo].[Zzzz_v02vMatter_CustomFields]
GO

CREATE   VIEW [dbo].[Zzzz_v02vMatter_CustomFields]
AS

SELECT        LTRIM(RTRIM(dbo.MattInf.MatterInfoMatterNum)) AS MatterInfoMatterNum, dbo.MattInf.MatterID, dbo.LnkCstfL.FieldID, LTRIM(RTRIM(dbo.LnkCstfL.FieldValue)) AS FieldValue, LTRIM(RTRIM(dbo.LnkCstTb.Template)) AS Template, dbo.LnkCstTb.TabID
, dbo.CustTab.TabName
FROM            dbo.LnkCstfL INNER JOIN
                         dbo.LnkCstTb ON dbo.LnkCstfL.LinkID = dbo.LnkCstTb.LinkID LEFT OUTER JOIN
                         dbo.MattInf ON dbo.LnkCstTb.LnkEntID = dbo.MattInf.MatterID LEFT OUTER JOIN
                         dbo.CustTab ON dbo.LnkCstTb.TabID = dbo.CustTab.TabID
WHERE        (dbo.LnkCstfL.FieldValue > '') 

GO


IF object_ID(N'[dbo].[010_Relation]') IS NOT NULL 
           DROP VIEW [dbo].[010_Relation]
GO

-- 010_Relation
CREATE   VIEW dbo.[010_Relation] AS
SELECT * FROM dbo.vw_Adapter_Relation;

GO


IF object_ID(N'[dbo].[Zzzz_v02vMatterInformation_Purged]') IS NOT NULL 
           DROP VIEW [dbo].[Zzzz_v02vMatterInformation_Purged]
GO

CREATE   VIEW [dbo].[Zzzz_v02vMatterInformation_Purged]
AS
SELECT TOP (100) PERCENT CASE WHEN (isnull(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoFirst)), '') = '') THEN isnull(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoLastName)), '') 
 ELSE dbo.ADDRINF.AddressInfoFirst END + ISNULL(CASE WHEN (CASE WHEN (isnull(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoFirst)), '') = '') THEN isnull(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoLastName)), '') 
 ELSE dbo.ADDRINF.AddressInfoFirst END = '') THEN ISNULL(RTRIM(LTRIM(dbo.AddrInf.AddressInfoCompany)), '') END, '') AS [Contact First Name]
 , CASE WHEN (isnull(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoFirst)), '') = '') 
 THEN '' ELSE isnull(dbo.ADDRINF.AddressInfoLastName, '') END AS [Contact Last Name]
 ,'' as [Display-Name]
 ,LTRIM(RTRIM(CASE WHEN (dbo.MATTINF.MatterInfoStatus = 0) THEN dbo.MATTINF.MatterInfoMatterNum ELSE SUBSTRING(dbo.MATTINF.MatterInfoMatterNum, 3, 15) END)) AS [Matter File #]
,CASE WHEN (dbo.MattInf.MatterInfoStatus = 0) AND (dbo.MattInf.MatterInfoCreditHold in (0,1,2,3))
THEN 'ACTIVE' ELSE 'INACTIVE' END AS Status
, ISNULL(RTRIM(LTRIM(dbo.MattInf.MatterInfoFileDesc)), '') AS [Matter Name]
, CASE WHEN (len(MatterInfoOpenDate) <> 8) THEN '' ELSE (CASE WHEN ISDATE(MatterInfoOpenDate)=1 THEN CONVERT(char(10), CONVERT(DATETIME, CONVERT(CHAR(8), MatterInfoOpenDate)), 121) ELSE '' end) END AS [Matter Open Date]
, RTRIM(LTRIM(dbo.LawInf.LawInfLawyerName)) AS [Matter Owner]
, ISNULL(dbo.TBAcctI.TBankAcctInfBank, '') AS [Trust Bank Index #]
 , ISNULL(CASE WHEN (ISNULL(dbo.MattBill.MatterBillSettingsQuotedType, 1) = 1) OR
 (dbo.MattBill.MatterBillSettingsQuotedType = 3) OR
 (dbo.MattBill.MatterBillSettingsQuotedType = 4) OR
 (dbo.MattBill.MatterBillSettingsQuotedType = 7) THEN 'Hourly' END, '') + ISNULL(CASE WHEN (dbo.MattBill.MatterBillSettingsQuotedType = 2) OR
 (dbo.MattBill.MatterBillSettingsQuotedType = 5) OR
 (dbo.MattBill.MatterBillSettingsQuotedType = 6) OR
 (dbo.MattBill.MatterBillSettingsQuotedType = 8) OR
 (dbo.MattBill.MatterBillSettingsQuotedType = 9) THEN 'FLAT' END, '') + ISNULL(CASE WHEN (dbo.MattBill.MatterBillSettingsQuotedType = 0) THEN 'Contingency' END, '') AS [Billing Method]
 ,  (CASE mattbill.MatterBillSettingsBillFrequency WHEN 73 THEN 'Include'
WHEN 77 THEN 'Monthly' WHEN 81 THEN 'Quarterly' WHEN 83 THEN 'Semi-Annually'
WHEN 65 THEN 'Annually' WHEN 88 THEN 'Exclude' WHEN 79 THEN 'Cycle1'
WHEN 84 THEN 'Cycle2' WHEN 72 THEN 'Cycle3' WHEN 70 THEN 'Cycle4'
WHEN 86 THEN 'Cycle5' WHEN 69 THEN 'Cycle6' WHEN 89 THEN 'Cycle7'
WHEN 74 THEN 'Cycle8' WHEN 66 THEN 'Cycle9' WHEN 67 THEN 'Cycle10'
WHEN 71 THEN 'Cycle11' WHEN 76 THEN 'Cycle12' END) AS [Billing Frequency]
, ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoExtraCaseNote1)), N'') 
 + N' ' + ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoExtraCaseNote2)), N'') + N' ' + ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoExtraCaseNote3)), N'') + N' ' + ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoExtraCaseNote4)), N'') 
 + N' ' + ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoExtraCaseNote5)), N'') + N' ' + ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoExtraCaseNote6)), N'') + N' ' + ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoCollectionNotes)), N'') 
 + N' ' + ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoExtraCollectNote1)), N'') + N' ' + ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoExtraCollectNote2)), N'') + N' ' + ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoExtraCollectNote3)), N'') 
 + N' ' + ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoExtraCollectNote4)), N'') + N' ' + ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoExtraCollectNote5)), N'') + N' ' + ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoExtraCollectNote6)), N'') AS Notes
 , '' AS Taxable
, RTRIM(LTRIM(dbo.AreaLaw.AreaOfLawNickName)) + '-' + RTRIM(LTRIM(dbo.AreaLaw.AreaOfLawName)) AS [Area-Of-Law]
,'' as [Ebilling Enabled]
,'' as [E-Billing-Client-Matter-Id]
,dbo.Contact.ContactID as [Contact-Key (Do not change)]
,dbo.MattInf.MatterID as [Matter-Key (Do not change)]

,dbo.MattInf.MatterID, dbo.Contact.ContactID

, dbo.ClntInf.ClientInfoClientNum AS Client_No, CONVERT(DECIMAL(18,2),dbo.MattInf.MatterInfoDefRateAmt) AS MatterInfoDefRateAmt, (CASE WHEN dbo.MattBal.MatterInfoLastTrust <> 0 THEN CONVERT(NVARCHAR(4), LEFT(dbo.MattBal.MatterInfoLastTrust, 4)) 
 + '-' + CONVERT(NVARCHAR(2), SUBSTRING(CONVERT(NVARCHAR(MAX), dbo.MattBal.MatterInfoLastTrust), 5, 2)) + '-' + CONVERT(NVARCHAR(2), RIGHT(dbo.MattBal.MatterInfoLastTrust, 2)) 
 ELSE CONVERT(NVARCHAR(MAX), dbo.MattBal.MatterInfoLastTrust) END) AS MatterInfoLastTrust, 
 dbo.MattInf.MatterInfoMatterNum
 , CONVERT(DECIMAL(18,2),ISNULL(MattBal.MatterInfoTrustBal, 0) + ISNULL(MattBal.MatterInfoTrustBal1, 0) + ISNULL(MattBal.MatterInfoTrustBal2, 0) + ISNULL(MattBal.MatterInfoTrustBal3, 0) 
 + ISNULL(MattBal.MatterInfoTrustBal4, 0) + ISNULL(MattBal.MatterInfoTrustBal5, 0) + ISNULL(MattBal.MatterInfoTrustBal6, 0) + ISNULL(MattBal.MatterInfoTrustBal7, 0) + ISNULL(MattBal.MatterInfoTrustBal8, 0) 
 + ISNULL(MattBal.MatterInfoTrustBal9, 0) + ISNULL(MattBal.MatterInfoTrustBal10, 0)) AS MatterInfoTrustBal, CONVERT(DECIMAL(18,2),MattBal.MatterInfoARBal) AS MatterInfoARBal, CONVERT(DECIMAL(18,2),ISNULL(MattBal.MatterInfoTotFees, 0) - ISNULL(MattBal.MatterInfoBilledFees, 0)) AS UnbilledFees, CONVERT(DECIMAL(18,2),ISNULL(MattBal.MatterInfoTotDisbs, 0) - ISNULL(MattBal.MatterInfoBilledDisbs, 0)) AS UnbilledExpenses
 , RTRIM(LTRIM(reflaw.LawInfLawyerName)) AS AssignedLawyer
, RTRIM(LTRIM(dbo.PCUser.PClawUserName)) AS AssistantAssigned
, RTRIM(LTRIM(dbo.PCUser.PClawUserDescr)) AS AssistantAssignedDescr
, RTRIM(LTRIM(clientintro.LawInfLawyerName)) AS ClientIntroducing
, LTRIM(RTRIM(STUFF((SELECT ', ' + matintrolaw.LawInfLawyerName 
		 FROM dbo.MattInf AS m 
		 LEFT OUTER JOIN CaseLwyr AS mi ON mi.MatterID = m.MatterID 
		 LEFT OUTER JOIN dbo.LawInf AS matintrolaw ON mi.LawyerID = matintrolaw.LawyerID 
		 WHERE dbo.MattInf.MatterID = m.MatterID 
 FOR XML PATH('')), 1, 1, ''))) AS MatterIntroducing, dbo.MattInf.MatterInfoDefRateType
 , dbo.ClntInf.ClientInfoSecondaryPersonID AS Additional_Client_ID, LTRIM(RTRIM(sec_contact.ContactSortName)) AS Additional_Client_Name, LTRIM(RTRIM(Majorclient.ClientInfoClientNum)) AS MajorClient_ClientNumber
 , LTRIM(RTRIM(Majorclient.ClientInfoDisplayAs)) AS MajorClient_ClientDisplayName
 ,LTRIM(RTRIM(dbo.MattInf.MatterInfoReferredBy)) AS Referral
 ,CASE WHEN (len(dbo.MattInf.MatterInfoDestroyDate) = 8) THEN CASE WHEN ISDATE(MatterInfoDestroyDate)=1 THEN CONVERT(char(10), CONVERT(DATETIME, CONVERT(CHAR(8), dbo.MattInf.MatterInfoDestroyDate)), 121) ELSE '' END END AS Matter_Destroy_Date
 , ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoCaseNotes)), N'') AS Memo
 ,RTRIM(LTRIM(dbo.LawInf.LawInfNickName)) AS MatterOwnerNameInitials
 , RTRIM(LTRIM(dbo.AreaLaw.AreaOfLawNickName)) AS [Type of Law Initials]
, (CASE WHEN LTRIM(RTRIM(dbo.MattInf.MatterInfoMatterNum)) LIKE '%[__]%' THEN left(dbo.MattInf.MatterInfoMatterNum, charindex('_', dbo.MattInf.MatterInfoMatterNum) - 1)
		WHEN LTRIM(RTRIM(dbo.MattInf.MatterInfoMatterNum)) LIKE '% %' THEN left(dbo.MattInf.MatterInfoMatterNum, charindex(' ', dbo.MattInf.MatterInfoMatterNum) - 1)
		ELSE LTRIM(RTRIM(dbo.MattInf.MatterInfoMatterNum)) END) AS MatterNum_Per_LOC
FROM dbo.AddrInf RIGHT OUTER JOIN
 dbo.Person INNER JOIN
 dbo.Contact ON dbo.Person.PersonInfoID = dbo.Contact.PersonID RIGHT OUTER JOIN
 dbo.ClntInf ON dbo.Person.PersonInfoID = dbo.ClntInf.PersonID ON dbo.AddrInf.AddressID = dbo.Person.PersonInfoMainAddressID RIGHT OUTER JOIN
 dbo.TBAcctI RIGHT OUTER JOIN
 dbo.MattBill RIGHT OUTER JOIN
 dbo.AreaLaw RIGHT OUTER JOIN
 dbo.LawInf RIGHT OUTER JOIN
 dbo.MattInf ON dbo.LawInf.LawyerID = dbo.MattInf.MatterInfoRespLwyr ON dbo.AreaLaw.AreaOfLawID = dbo.MattInf.MatterInfoTypeofLaw ON 
 dbo.MattBill.MatterBillSettingsSeqID = dbo.MattInf.MatterInfoSpareLong2 LEFT OUTER JOIN
 dbo.MattBal ON dbo.MattInf.MatterID = dbo.MattBal.MatterID ON dbo.TBAcctI.TBankAcctInfBankAccountID = dbo.MattBal.MatterInfoTrustAcct1 ON 
 dbo.ClntInf.ClientInfoClientID = dbo.MattInf.ClientInfoClientID
 LEFT OUTER JOIN dbo.LawInf as reflaw on reflaw.LawyerID= dbo.MattInf.MatterInfoRefLwyr
 LEFT OUTER JOIN dbo.PCUser ON dbo.MattInf.MatterInfoSecretaryID = dbo.PCUser.PCLawUserID
 LEFT OUTER JOIN dbo.LawInf as clientintro on clientintro.LawyerID= dbo.ClntInf.LawyerID
 LEFT OUTER JOIN Person AS sec_person ON sec_person.PersonInfoID = dbo.ClntInf.ClientInfoSecondaryPersonID
LEFT OUTER JOIN dbo.Contact AS sec_contact ON sec_contact.PersonID = sec_person.PersonInfoID
LEFT OUTER JOIN ClntInf AS Majorclient ON Majorclient.ClientInfoClientID = MattInf.MatterInfoMajorClientID
 WHERE (dbo.MattInf.MatterID IS NOT NULL)
AND dbo.MattInf.MatterInfoStatus = 2


GO


IF object_ID(N'[dbo].[011_Vendors]') IS NOT NULL 
           DROP VIEW [dbo].[011_Vendors]
GO

-- 011_Vendors
CREATE   VIEW dbo.[011_Vendors] AS
SELECT * FROM dbo.vw_Adapter_Vendors;

GO


IF object_ID(N'[dbo].[Zzzz_v14vAccountsPayable]') IS NOT NULL 
           DROP VIEW [dbo].[Zzzz_v14vAccountsPayable]
GO

CREATE   VIEW [dbo].[Zzzz_v14vAccountsPayable]
AS
SELECT dbo.APVendLi.APVendorListID
, ISNULL(LTRIM(RTRIM(dbo.APVendLi.APVendorListNickName)),'') AS APVendorListNickName
, ISNULL(LTRIM(RTRIM(dbo.APVendLi.APVendorListSortName)),'') AS APVendorListSortName
, CONVERT(char(10), CONVERT(DATETIME, CONVERT(CHAR(8), dbo.APInv.APInvoiceEntryDate)), 110) AS [Entry Date]
, CONVERT(char(10), CONVERT(DATETIME, CONVERT(CHAR(8), dbo.APInv.APInvoiceDueDate)), 110) AS [Due Date]
, ISNULL(LTRIM(RTRIM(dbo.APInv.APInvoiceInvNumr)),'') AS APInvoiceInvNumr
, ISNULL(LTRIM(RTRIM(dbo.APInv.APInvoiceExpl)),'') AS APInvoiceExpl
, CONVERT(DECIMAL(18,2),dbo.APInv.APInvoiceTotPaid) AS APInvoiceTotPaid
, CONVERT(DECIMAL(18,2),dbo.APInv.APInvoiceTotGST) AS APInvoiceTotGST
, CONVERT(DECIMAL(18,2),dbo.APInv.APInvoiceTotBasePST) AS APInvoiceTotBasePST
, CONVERT(DECIMAL(18,2),dbo.APInv.APInvoiceTotDisc) AS APInvoiceTotDisc 
, CONVERT(DECIMAL(18,2),dbo.APInv.APInvoiceTotBasePST) - CONVERT(DECIMAL(18,2),dbo.APInv.APInvoiceTotPaid ) AS Balance_WO_Discount
, CONVERT(DECIMAL(18,2),dbo.APInv.APInvoiceTotBasePST) - CONVERT(DECIMAL(18,2),dbo.APInv.APInvoiceTotPaid) - CONVERT(DECIMAL(18,2),dbo.APInv.APInvoiceTotDisc ) AS Balance
FROM dbo.APVendLi INNER JOIN
 dbo.APInv ON dbo.APVendLi.APVendorListID = dbo.APInv.APInvoiceVendorID 
WHERE (dbo.APVendLi.APVendorListStatus = 0) AND (dbo.APInv.APInvoiceStatus = 0) AND CONVERT(DECIMAL(18,2),dbo.APInv.APInvoiceTotBasePST) - CONVERT(DECIMAL(18,2),dbo.APInv.APInvoiceTotPaid) - CONVERT(DECIMAL(18,2),dbo.APInv.APInvoiceTotDisc) <> 0.00

GO


IF object_ID(N'[dbo].[012_Fee]') IS NOT NULL 
           DROP VIEW [dbo].[012_Fee]
GO

-- 012_Fee
CREATE   VIEW dbo.[012_Fee] AS
SELECT * FROM dbo.vw_Adapter_Fee;

GO


IF object_ID(N'[dbo].[Zzzz_vBillingDetail]') IS NOT NULL 
           DROP VIEW [dbo].[Zzzz_vBillingDetail]
GO

CREATE   VIEW [dbo].[Zzzz_vBillingDetail]
AS
SELECT CASE WHEN (ISNULL(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoFirst)), '') = '') THEN ISNULL(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoLastName)), '') ELSE RTRIM(LTRIM(dbo.ADDRINF.AddressInfoFirst)) 
 END + ISNULL(CASE WHEN (CASE WHEN (ISNULL(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoFirst)), '') = '') THEN ISNULL(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoLastName)), '') 
 ELSE RTRIM(LTRIM(dbo.ADDRINF.AddressInfoFirst)) END = '') THEN ISNULL(RTRIM(LTRIM(dbo.AddrInf.AddressInfoCompany)), '') END, '') 
 + ' ' + CASE WHEN (ISNULL(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoFirst)), '') = '') THEN '' ELSE RTRIM(LTRIM(dbo.ADDRINF.AddressInfoLastName)) END AS [Client Name], 
 RTRIM(LTRIM(dbo.ClntInf.ClientInfoSortName)) AS Client, RTRIM(LTRIM(dbo.MattInf.MatterInfoMatterNum)) AS [Matter No], ISNULL(dbo.MattInf.MatterInfoFileDesc, '') AS [Matter Name], 
 CASE WHEN (ISNULL(dbo.TimeEnt.TimeEntryInvDate, '') + ISNULL(dbo.GBAlloc.GBankAllocInfInvDate, '') + ISNULL(dbo.ARInv.ARInvoiceDate, '') > 0) THEN CONVERT(datetime, CONVERT(char(8), 
 ISNULL(dbo.TimeEnt.TimeEntryInvDate, '') + ISNULL(dbo.GBAlloc.GBankAllocInfInvDate, '') + ISNULL(dbo.ARInv.ARInvoiceDate, ''))) END AS [Invoice Date], CASE WHEN (dbo.TimeEnt.TimeEntryInvID <> 0) AND 
 (dbo.TranIDX.TranIndexEntryType < 5) THEN dbo.TimeEnt.TimeEntryAmount ELSE 0 END + CASE WHEN (dbo.TimeEnt.TimeEntryInvID <> 0) AND (dbo.TranIDX.TranIndexEntryType = 300) 
 THEN dbo.TimeEnt.TimeEntryAmount ELSE 0 END AS Billed_Fees, CASE WHEN (dbo.GBAlloc.GBankAllocInfInvID <> 0) THEN CASE WHEN (dbo.TranIDX.TranIndexEntryType = 1400) OR
 (dbo.TranIDX.TranIndexEntryType = 6500) OR
 (dbo.TranIDX.TranIndexEntryType = 1600) OR
 (dbo.TranIDX.TranIndexEntryType = 1650) OR
 (dbo.TranIDX.TranIndexEntryType = 1400) OR
 (dbo.TranIDX.TranIndexEntryType = 1402) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END ELSE 0 END AS Billed_Expenses, CASE WHEN (dbo.TranIDX.TranIndexEntryType = 400) AND 
 (dbo.TimeEnt.TimeEntryInvID <> 0) THEN dbo.TimeEnt.TimeEntryAmount ELSE 0 END AS GST_Fees, CASE WHEN (dbo.TranIDX.TranIndexEntryType = 1700) AND (dbo.GBAlloc.GBankAllocInfInvID <> 0) 
 THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END AS GST_Expenses, CASE WHEN (dbo.TranIDX.TranIndexEntryType = 401) THEN dbo.TimeEnt.TimeEntryAmount ELSE 0 END AS SalesTaxFees, 
 CASE WHEN (dbo.TranIDX.TranIndexEntryType = 1701) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END AS SalesTaxDisbs, ISNULL(dbo.GBRcptA.GBankARRcptAllocAmount, 0) AS [Amount Paid], 
 CASE WHEN (dbo.GBRcptA.GBankARRcptAllocPRID BETWEEN 5 AND 6) THEN GBankARRcptAllocAmount ELSE 0 END AS [Expense Receipt], CASE WHEN (dbo.GBRcptA.GBankARRcptAllocPRID = 3) 
 THEN GBankARRcptAllocAmount ELSE 0 END AS [Sales Tax Expense Receipt], CASE WHEN (dbo.GBRcptA.GBankARRcptAllocPRID = 4) THEN GBankARRcptAllocAmount ELSE 0 END AS [Sales Tax Fee Receipt], 
 CASE WHEN (dbo.GBRcptA.GBankARRcptAllocPRID = 1) THEN GBankARRcptAllocAmount ELSE 0 END AS [GST Expense Receipt], CASE WHEN (dbo.GBRcptA.GBankARRcptAllocPRID = 2) 
 THEN GBankARRcptAllocAmount ELSE 0 END AS [GST Fee receipt], CASE WHEN (dbo.GBRcptA.GBankARRcptAllocPRID > 6) THEN GBankARRcptAllocAmount ELSE 0 END AS [TK Receipt], 
 dbo.TranIDX.TranIndexStatus + ISNULL(dbo.GBRcptA.GBankARRcptAllocStatus, 0) AS Status, ISNULL(dbo.TimeEnt.TimeEntryInvID, 0) + ISNULL(dbo.GBAlloc.GBankAllocInfInvID, 0) 
 + ISNULL(dbo.GBRcptA.GBankARRcptAllocInvID, 0) AS InvoiceID, ISNULL(dbo.ARInv.ARInvoiceInvNumber, '') + ISNULL(dbo.TimeEnt.TimeEntryInvNumber, 0) + ISNULL(dbo.GBAlloc.GBankAllocInfInvNumber, 0) 
 AS [Invoice Number], dbo.GBRcptA.GBankARRcptAllocStatus, dbo.MattInf.MatterInfoStatus, CASE WHEN (dbo.TimeEnt.AreaofLawid = 5) THEN 0 ELSE ISNULL(dbo.TimeEnt.TimeEntryAmount, 0) 
 END AS TimeEntryAmount, CASE WHEN (dbo.TranIDX.TranIndexEntryType = 1803) THEN ISNULL(dbo.GBAlloc.GBankAllocInfAmount, 0) ELSE 0 END AS [GST Expense WriteOff], 
 CASE WHEN (dbo.TranIDX.TranIndexEntryType = 1801) THEN ISNULL(dbo.GBAlloc.GBankAllocInfAmount, 0) ELSE 0 END AS [SalesTax WriteOff], CASE WHEN (dbo.TranIDX.TranIndexEntryType = 1803) 
 THEN ISNULL(dbo.GBAlloc.GBankAllocInfAmount, 0) ELSE 0 END + CASE WHEN (dbo.TranIDX.TranIndexEntryType = 1801) THEN ISNULL(dbo.GBAlloc.GBankAllocInfAmount, 0) ELSE 0 END AS GST_ST_WO, 
 dbo.MattInf.MatterInfoCreditHold, CASE WHEN (dbo.TranIDX.TranIndexEntryType = 1899) OR
 (dbo.TranIDX.TranIndexEntryType = 1911) THEN ISNULL(dbo.GBAlloc.GBankAllocInfAmount, 0) ELSE 0 END AS Expense_WriteOff, CASE WHEN (dbo.TranIDX.TranIndexEntryType = 1400) OR
 (dbo.TranIDX.TranIndexEntryType = 6500) OR
 (dbo.TranIDX.TranIndexEntryType = 1600) OR
 (dbo.TranIDX.TranIndexEntryType = 1650) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END AS Expense_Value, dbo.GBRcptA.GBankARRcptAllocAmount AS Receipt_Total, 
 CAST(ISNULL(dbo.GBAlloc.GBankAllocInfAmount, 0) AS DECIMAL(18, 3)) AS GBAlloc_Amt, ISNULL(dbo.GBRcptA.GBankARRcptAllocDate, 0) AS [Receipt Date], dbo.TranIDX.TranIndexEntryType, 
 dbo.ClntInf.PersonID
FROM dbo.GBRcptA RIGHT OUTER JOIN
 dbo.ClntInf INNER JOIN
 dbo.MattInf ON dbo.ClntInf.ClientInfoClientID = dbo.MattInf.ClientInfoClientID INNER JOIN
 dbo.TranIDX ON dbo.MattInf.MatterID = dbo.TranIDX.MatterID INNER JOIN
 dbo.Person ON dbo.ClntInf.PersonID = dbo.Person.PersonInfoID INNER JOIN
 dbo.AddrInf ON dbo.Person.PersonInfoMainAddressID = dbo.AddrInf.AddressID LEFT OUTER JOIN
 dbo.ARInv ON dbo.TranIDX.TranIndexSequenceID = dbo.ARInv.InvoiceID ON dbo.GBRcptA.GBankARRcptAllocInvID = dbo.ARInv.InvoiceID LEFT OUTER JOIN
 dbo.GBAlloc ON dbo.TranIDX.TranIndexSequenceID = dbo.GBAlloc.GBankAllocInfAllocID LEFT OUTER JOIN
 dbo.TimeEnt ON dbo.TranIDX.TranIndexSequenceID = dbo.TimeEnt.EntryID
WHERE (ISNULL(dbo.TimeEnt.TimeEntryInvID, 0) + ISNULL(dbo.GBAlloc.GBankAllocInfInvID, 0) + ISNULL(dbo.GBRcptA.GBankARRcptAllocInvID, 0) > 0) AND 
 (dbo.TranIDX.TranIndexStatus + ISNULL(dbo.GBRcptA.GBankARRcptAllocStatus, 0) = 0) AND (dbo.MattInf.MatterInfoStatus = 0) AND (dbo.MattInf.MatterInfoCreditHold = 0)

GO


IF object_ID(N'[dbo].[013_Cost]') IS NOT NULL 
           DROP VIEW [dbo].[013_Cost]
GO

-- 013_Cost
CREATE   VIEW dbo.[013_Cost] AS
SELECT * FROM dbo.vw_Adapter_Cost;

GO


IF object_ID(N'[dbo].[zzzz_View_ListOfExplanationCodes]') IS NOT NULL 
           DROP VIEW [dbo].[zzzz_View_ListOfExplanationCodes]
GO

CREATE   VIEW [dbo].[zzzz_View_ListOfExplanationCodes]
AS

WITH CTE_ActCode_Flag_Actual AS
(
SELECT *
, (CASE WHEN ActivityCodesFlags>768 THEN ActivityCodesFlags-768 
		WHEN ActivityCodesFlags BETWEEN 512 AND 768 THEN ActivityCodesFlags-512 
		WHEN ActivityCodesFlags BETWEEN 256 AND 512 THEN ActivityCodesFlags-256 ELSE ActivityCodesFlags END) AS ActivityCodesFlags_Actual

FROM ActCode 
)
SELECT  ISNULL(LTRIM(RTRIM(AC.ActivityCodesNickname)), N'') AS Expense_Code
	  , ISNULL(LTRIM(RTRIM(AC.ActivityCodesName)), N'') AS Expense_Code_Name
	  , AC.ActivityCodesStatus 
	  , (CASE AC.ActivityCodesStatus WHEN 0 THEN 'Active' WHEN 1 THEN 'Inactive' WHEN 2 THEN 'Archived' END) AS ActivityCodesStatus_Desc
	  , MAX(GBAlloc.GBankAllocInfInvDate) AS LastTransDate
	  , (CASE WHEN Actual.ActivityCodesFlags_Actual IN (8,24,9,40,56,41) THEN 'Expense Entries'
		WHEN Actual.ActivityCodesFlags_Actual IN (12,28,13,45,60,44) THEN 'All Entries'
		WHEN Actual.ActivityCodesFlags_Actual IN (4) THEN 'Time Entries' END) AS Categorization
	 , dbo.GLAcct.GLAccountNickName
	 , dbo.GLAcct.GLAccountAcctName
	 , AC.ActivityCodesRateAmt AS [Unit Price]
	 , (CASE WHEN AC.ActivityCodesFlags IN (9,13) OR AC.ActivityCodesFlags>40 THEN 'True' ELSE 'False' END) AS [Group similar charges for invoice printing]
	 ,AC.ActivityCodesID as id
FROM dbo.ActCode AS AC
INNER JOIN CTE_ActCode_Flag_Actual AS Actual ON AC.ActivityCodesID = Actual.ActivityCodesID
LEFT OUTER JOIN dbo.GBAlloc ON dbo.GBAlloc.GBankAllocInfActivityID = AC.ActivityCodesID
LEFT OUTER JOIN dbo.GLAcct on dbo.GLAcct.GLAcctID=AC.GLID
WHERE AC.ActivityCodesStatus=0

GROUP BY ISNULL(LTRIM(RTRIM(AC.ActivityCodesNickname)), N''), ISNULL(LTRIM(RTRIM(AC.ActivityCodesName)), N''), AC.ActivityCodesStatus, Actual.ActivityCodesFlags_Actual,dbo.GLAcct.GLAccountNickName
	 , dbo.GLAcct.GLAccountAcctName, AC.ActivityCodesRateAmt, AC.ActivityCodesFlags, AC.ActivityCodesID

UNION ALL

select  ISNULL(dbo.TaskList.TaskListNickName, N'') AS Expense_Code
	  , ISNULL(dbo.TaskList.TaskListName, N'') AS Expense_Code_Name
	  ,TASKLISTStatus AS ActivityCodesStatus
	  , (CASE TASKLISTStatus WHEN 0 THEN 'Active' WHEN 1 THEN 'Inactive' WHEN 2 THEN 'Archived' END) AS TASKLISTStatus_Desc
	  , MAX(dbo.TimeEnt.TimeEntryDate) AS LastTransDate
	  , 'Time Entries(Task)' AS Categorization
	  ,'' AS GLAccountNickName
	 ,'' AS GLAccountAcctName
	 , 0 AS [Unit Price]
	 , 'False' AS 'Group similar charges for invoice printing'
	 ,TaskList.TaskListID as id
from dbo.TaskList
LEFT OUTER JOIN dbo.TimeEnt ON dbo.TimeEnt.AreaOfLawID = dbo.TaskList.TaskListID
WHERE TASKLISTStatus=0
AND NOT EXISTS (SELECT * FROM dbo.ActCode WHERE dbo.TaskList.TaskListNickName=dbo.ActCode.ActivityCodesNickname AND dbo.ActCode.ActivityCodesStatus=0) --AND dbo.ActCode.ActivityCodesFlags NOT IN (8,24,9,40,56,41))
GROUP BY ISNULL(dbo.TaskList.TaskListNickName, N'')
	  , ISNULL(dbo.TaskList.TaskListName, N''),TASKLISTStatus, TaskList.TaskListID


GO


IF object_ID(N'[dbo].[014_Payment]') IS NOT NULL 
           DROP VIEW [dbo].[014_Payment]
GO

-- 014_Payment
CREATE   VIEW dbo.[014_Payment] AS
SELECT * FROM dbo.vw_Adapter_Payment;

GO


IF object_ID(N'[dbo].[Zzzz_vTransactions]') IS NOT NULL 
           DROP VIEW [dbo].[Zzzz_vTransactions]
GO

CREATE   VIEW [dbo].[Zzzz_vTransactions]
AS
SELECT TOP (100) PERCENT CASE WHEN (dbo.TimeEnt.TimeEntryHoldFlag = 3) AND (len(dbo.TimeEnt.TimeEntryActualHours) <> 10) THEN CAST(dbo.TimeEnt.TimeEntryActualHours / 3600.0 AS DECIMAL(5, 1)) 
 ELSE 0 END AS Add_to_Total_Hours_Only, CASE WHEN (dbo.TimeEnt.TimeEntryHoldFlag = 3) THEN dbo.TimeEnt.TimeEntryAmount ELSE 0 END AS Add_to_Total_Only, CASE WHEN (dbo.TaskList.TaskListCategory = 1000) AND 
 (len(dbo.TimeEnt.TimeEntryActualHours) <> 10) THEN CAST(dbo.TimeEnt.TimeEntryActualHours / 3600.0 AS DECIMAL(5, 1)) ELSE 0 END AS Adjusted_Hours, CASE WHEN (dbo.TaskList.TaskListCategory = 1000) 
 THEN dbo.TimeEnt.TimeEntryAmount ELSE 0 END AS Adjusted_Value, CASE WHEN (dbo.TranIDX.TranIndexEntryType = 1101) THEN 'P' ELSE '' END + CASE WHEN (dbo.TranIDX.TranIndexEntryType = 3073) 
 THEN 'I' ELSE '' END + CASE WHEN (dbo.TranIDX.TranIndexEntryType = 1102) THEN 'C' ELSE '' END + CASE WHEN (dbo.TranIDX.TranIndexEntryType = 999) OR
 (dbo.TranIDX.TranIndexEntryType = 1899) OR
 (dbo.TranIDX.TranIndexEntryType = 1911) OR
 (dbo.TranIDX.TranIndexEntryType = 1801) OR
 (dbo.TranIDX.TranIndexEntryType = 1803) THEN 'O' ELSE '' END + CASE WHEN (dbo.TranIDX.TranIndexEntryType = 2049) THEN 'T' ELSE '' END + CASE WHEN (dbo.TranIDX.TranIndexEntryType = 2052) 
 THEN 'F' ELSE '' END AS AR_Type, dbo.AreaLaw.AreaOfLawID AS Area_of_Law_ID, dbo.AreaLaw.AreaOfLawName AS Area_of_Law_Name, dbo.AreaLaw.AreaOfLawNickName AS Area_of_Law_NickName, 
 ISNULL(dbo.TaskList.TaskListNickName, '') + ISNULL(dbo.ActCode.ActivityCodesNickname, '') AS Bill_Code, ISNULL(dbo.TaskList.TaskListName, '') + ISNULL(dbo.ActCode.ActivityCodesName, '') AS Bill_Code_Desc, 
 CASE WHEN (dbo.TaskList.TaskListCategory = 1) AND (len(dbo.TimeEnt.TimeEntryActualHours) <> 10) THEN CAST(dbo.TimeEnt.TimeEntryActualHours / 3600.0 AS DECIMAL(5, 1)) ELSE 0 END AS Billable_Hours, 
 CASE WHEN (dbo.TranIDX.TranIndexEntryType < 5) AND (dbo.TaskList.TaskListCategory = 1) THEN dbo.TimeEnt.TimeEntryAmount ELSE 0 END AS Billable_Value, CASE WHEN (dbo.TranIDX.TranIndexEntryType = 3073) 
 THEN isnull(dbo.ARINV.ARInvoiceFees, 0) + isnull(dbo.ARINV.ARInvoiceDisbs, 0) + isnull(dbo.ARINV.ARInvoiceGSTFees, 0) + isnull(dbo.ARINV.ARInvoiceGSTDisbs, 0) + isnull(dbo.ARINV.ARInvoiceSalesTaxFees, 0) 
 + isnull(dbo.ARINV.ARInvoiceSalesTaxDisbs, 0) ELSE 0 END AS Billed_Amount, CASE WHEN (dbo.GBAlloc.GBankAllocInfInvID <> 0) THEN CASE WHEN (dbo.TranIDX.TranIndexEntryType = 1400) OR
 (dbo.TranIDX.TranIndexEntryType = 6500) OR
 (dbo.TranIDX.TranIndexEntryType = 1600) OR
 (dbo.TranIDX.TranIndexEntryType = 1650) OR
 (dbo.TranIDX.TranIndexEntryType = 1400) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END ELSE 0 END AS Billed_Expenses, CASE WHEN (dbo.TranIDX.TranIndexEntryType = 1700) AND 
 (dbo.GBAlloc.GBankAllocInfInvID <> 0) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END AS [Billed Expense GST], CASE WHEN (dbo.TimeEnt.TimeEntryInvID <> 0) AND (dbo.TranIDX.TranIndexEntryType < 5) 
 THEN dbo.TimeEnt.TimeEntryAmount ELSE 0 END + CASE WHEN (dbo.TimeEnt.TimeEntryInvID <> 0) AND (dbo.TranIDX.TranIndexEntryType = 300) THEN dbo.TimeEnt.TimeEntryAmount ELSE 0 END AS Billed_Fees, 
 CASE WHEN (dbo.TranIDX.TranIndexEntryType = 400) AND (dbo.TimeEnt.TimeEntryInvID <> 0) THEN dbo.TimeEnt.TimeEntryAmount ELSE 0 END AS [Billed Fee GST], CASE WHEN (dbo.TranIDX.TranIndexEntryType = 803) AND 
 (dbo.TimeEnt.TimeEntryInvID <> 0) THEN dbo.TimeEnt.TimeEntryAmount ELSE 0 END AS [Billed Fee GST WO], CASE WHEN (dbo.TranIDX.TranIndexEntryType = 1803) AND (dbo.GBAlloc.GBankAllocInfInvID <> 0) 
 THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END AS [Billed Expense GST WO], CASE WHEN (len(dbo.TimeEnt.TimeEntryActualHours) <> 10) AND (dbo.TimeEnt.TimeEntryInvID <> 0) 
 THEN CAST(dbo.TimeEnt.TimeEntryActualHours / 3600.0 AS DECIMAL(5, 1)) ELSE 0 END AS Billed_Hours, CASE WHEN (ISNULL(dbo.TimeEnt.TimeEntryInvDate, '') + ISNULL(dbo.GBAlloc.GBankAllocInfInvDate, '') 
 + ISNULL(dbo.ARInv.ARInvoiceDate, '') > 0) THEN CONVERT(DATETIME, CONVERT(CHAR(8), ISNULL(dbo.TimeEnt.TimeEntryInvDate, '') + ISNULL(dbo.GBAlloc.GBankAllocInfInvDate, '') + ISNULL(dbo.ARInv.ARInvoiceDate, ''))) 
 END AS Date_Invoice, CASE WHEN (LEN(dbo.GBRcptA.GBankARRcptAllocDate) = 8) THEN CONVERT(DATETIME, CONVERT(CHAR(8), dbo.GBRcptA.GBankARRcptAllocDate)) END AS Date_Receipt, CONVERT(DATETIME, 
 CONVERT(CHAR(8), dbo.TimeEnt.TimeEntryDate)) AS Date_Time_Entry, CASE WHEN isnull(CASE WHEN (LEN(dbo.GBRcptA.GBankARRcptAllocDate) = 8) THEN CONVERT(DATETIME, CONVERT(CHAR(8), 
 dbo.GBRcptA.GBankARRcptAllocDate)) END, '') = '' THEN CASE WHEN (len(dbo.TranIDX.TranIndexDate) = 8) THEN CONVERT(DATETIME, CONVERT(CHAR(8), dbo.TranIDX.TranIndexDate)) 
 END ELSE CASE WHEN (LEN(dbo.GBRcptA.GBankARRcptAllocDate) = 8) THEN CONVERT(DATETIME, CONVERT(CHAR(8), dbo.GBRcptA.GBankARRcptAllocDate)) END END AS Date_Transaction, 
 CASE WHEN (len(dbo.TranIDX.TranIndexEnteredDate) = 8) THEN CONVERT(DATETIME, CONVERT(CHAR(8), dbo.TranIDX.TranIndexEnteredDate)) END AS Date_Transaction_Entry, dbo.TranIDX.TranIndexSequenceID AS Entry_ID, 
 ISNULL(dbo.TranIDX.TranIndexStatus, 0) + ISNULL(dbo.GBRcptA.GBankARRcptAllocStatus, 0) AS Entry_Status, ISNULL(dbo.ActCode.ActivityCodesNickname, N'') AS Expense_Code, ISNULL(dbo.ActCode.ActivityCodesName, N'') 
 AS Expense_Code_Name, CASE WHEN (dbo.TranIDX.TranIndexEntryType = 1400) OR
 (dbo.TranIDX.TranIndexEntryType = 6500) THEN 'Hard' ELSE '' END + CASE WHEN (dbo.TranIDX.TranIndexEntryType = 1600) THEN 'Soft' ELSE '' END AS Expense_Cost_Type, 
 ISNULL(CASE WHEN (dbo.TranIDX.TranIndexEntryType = 1400) OR
 (dbo.TranIDX.TranIndexEntryType = 6500) OR
 (dbo.TranIDX.TranIndexEntryType = 1650) OR
 (dbo.TranIDX.TranIndexEntryType = 1600) THEN dbo.GBAlloc.GBankAllocInfExplanation ELSE '' END + CASE WHEN (dbo.GBAlloc.GBankAllocInfActivityID > 0) 
 THEN dbo.ActCode.ActivityCodesName + ' ' + dbo.GBAlloc.GBankAllocInfExplanation ELSE dbo.GBAlloc.GBankAllocInfExplanation END, '') AS Expense_Description, dbo.GLAcct.GLAccountNickName AS Expense_GL_Code, 
 dbo.GLAcct.GLAccountAcctName AS Expense_GL_Code_Name, CASE WHEN (dbo.GBRcptA.GBankARRcptAllocPRID = 5) THEN dbo.GBRcptA.GBankARRcptAllocAmount ELSE 0 END AS Expense_Hard_Costs_Receipt, 
 CASE WHEN (dbo.TranIDX.TranIndexEntryType = 1400) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END AS Expense_Hard_Costs_Value, CASE WHEN (dbo.TranIDX.TranIndexEntryType = 1911) 
 THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END AS [Expense_Hard_Costs_Write-off], dbo.GBAlloc.GBankAllocInfRate AS Expense_Price, dbo.GBAlloc.GBankAllocInfQuantity AS Expense_Quantity, 
 CASE WHEN (dbo.GBRcptA.GBankARRcptAllocPRID BETWEEN 5 AND 6) THEN dbo.GBRcptA.GBankARRcptAllocAmount ELSE 0 END AS Expense_Receipt, CASE WHEN (dbo.GBRcptA.GBankARRcptAllocPRID = 6) 
 THEN dbo.GBRcptA.GBankARRcptAllocAmount ELSE 0 END AS Expense_Soft_Cost_Receipt, CASE WHEN (dbo.TranIDX.TranIndexEntryType = 1600) OR
 (dbo.TranIDX.TranIndexEntryType = 1650) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END AS Expense_Soft_Costs_Value, CASE WHEN (dbo.TranIDX.TranIndexEntryType = 1899) 
 THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END AS [Expense_Soft_Costs_Write-off], CASE WHEN (dbo.TranIDX.TranIndexEntryType = 1400) OR
 (dbo.TranIDX.TranIndexEntryType = 6500) OR
 (dbo.TranIDX.TranIndexEntryType = 1600) OR
 (dbo.TranIDX.TranIndexEntryType = 1650) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END AS Expense_Value, CASE WHEN (dbo.TranIDX.TranIndexEntryType = 1899) OR
 (dbo.TranIDX.TranIndexEntryType = 1911) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END AS Expense_Write_off, CASE WHEN (dbo.TranIDX.TranIndexEntryType = 999) 
 THEN dbo.TimeEnt.TimeEntryAmount ELSE 0 END AS Fee_WO, dbo.GBAlloc.GBankAllocInfAmount AS GBAllocAmount, dbo.GBRcptA.GBankARRcptAllocAmount, CASE WHEN (dbo.TranIDX.TranIndexEntryType = 1700) 
 THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END AS GST_Expense, CASE WHEN (dbo.GBRcptA.GBankARRcptAllocPRID = 1) THEN dbo.GBRcptA.GBankARRcptAllocAmount ELSE 0 END AS GST_Expense_Receipt, 
 CASE WHEN (dbo.TranIDX.TranIndexEntryType = 400) THEN dbo.TimeEnt.TimeEntryAmount ELSE 0 END AS GST_Fee, CASE WHEN (dbo.GBRcptA.GBankARRcptAllocPRID = 2) 
 THEN dbo.GBRcptA.GBankARRcptAllocAmount ELSE 0 END AS GST_Fee_Receipt, CASE WHEN (dbo.TranIDX.TranIndexEntryType = 1803) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END AS [GST_Expense_Write-off], 
 CASE WHEN (dbo.TimeEnt.TimeEntryHoldFlag BETWEEN 1 AND 4) THEN 1 ELSE 0 END + CASE WHEN (dbo.TranIDX.TranIndexEntryType = 1400) OR
 (dbo.TranIDX.TranIndexEntryType = 6500) OR
 (dbo.TranIDX.TranIndexEntryType = 1600) AND (dbo.GBAlloc.GBankAllocInfHoldFlag BETWEEN 1 AND 2) THEN 1 ELSE 0 END AS Hold_Bill, (CASE WHEN (dbo.GBAlloc.GBankAllocInfHoldFlag = 1) THEN 'Hold' ELSE '' END) 
 + (CASE WHEN (dbo.GBAlloc.GBankAllocInfHoldFlag = 2) THEN 'Never Bill' ELSE 'No Hold' END) AS [Hold_Expense_ Status], CASE WHEN (dbo.TranIDX.TranIndexEntryType = 1400) OR
 (dbo.TranIDX.TranIndexEntryType = 6500) OR
 (dbo.TranIDX.TranIndexEntryType = 1600) AND (dbo.GBAlloc.GBankAllocInfHoldFlag BETWEEN 1 AND 2) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END AS [Hold_Expense_ Value], 
 CASE WHEN (dbo.TimeEnt.TimeEntryHoldFlag = 1) OR
 (dbo.TimeEnt.TimeEntryHoldFlag = 4) AND (len(dbo.TimeEnt.TimeEntryActualHours) <> 10) THEN CAST(dbo.TimeEnt.TimeEntryActualHours / 3600.0 AS DECIMAL(5, 1)) ELSE 0 END AS Hold_Time_Hours, 
 CASE WHEN (dbo.TimeEnt.TimeEntryHoldFlag = 1) THEN 'Hold' ELSE '' END + CASE WHEN (dbo.TimeEnt.TimeEntryHoldFlag = 2) THEN 'No Charge' ELSE '' END + CASE WHEN (dbo.TimeEnt.TimeEntryHoldFlag = 4) 
 THEN 'Never Bill' ELSE '' END + CASE WHEN (dbo.TimeEnt.TimeEntryHoldFlag = 0) THEN 'No Hold' ELSE '' END AS Hold_Time_Status, CASE WHEN (dbo.TranIDX.TranIndexEntryType < 5) AND 
 (dbo.TimeEnt.TimeEntryHoldFlag = 1) OR
 (dbo.TimeEnt.TimeEntryHoldFlag = 4) THEN dbo.TimeEnt.TimeEntryAmount ELSE 0 END AS Hold_Time_Value, dbo.TimeEnt.TimeEntryActualRate AS Hourly_Rate, CASE WHEN (len(dbo.TimeEnt.TimeEntryActualHours) <> 10) 
 THEN CAST(dbo.TimeEnt.TimeEntryActualHours / 3600.0 AS DECIMAL(5, 1)) ELSE 0 END AS Hours_Worked, CASE WHEN (dbo.GBRcptA.GBankARRcptAllocPRID = 8) 
 THEN dbo.GBRcptA.GBankARRcptAllocAmount ELSE 0 END AS Interest_Collected_Value, 
 dbo.ARInv.ARInvoiceFees + dbo.ARInv.ARInvoiceDisbs + dbo.ARInv.ARInvoiceGSTFees + dbo.ARInv.ARInvoiceGSTDisbs + dbo.ARInv.ARInvoiceSalesTaxFees + dbo.ARInv.ARInvoiceSalesTaxDisbs AS Invoice_Amount_To_Group,
 CASE WHEN (ISNULL(dbo.TimeEnt.TimeEntryInvID, 0) + ISNULL(dbo.GBAlloc.GBankAllocInfInvID, 0) + ISNULL(dbo.ARInv.InvoiceID, 0) > 0) THEN isnull(dbo.TimeEnt.TimeEntryInvID, 0) + ISNULL(dbo.GBAlloc.GBankAllocInfInvID, 
 0) + ISNULL(dbo.ARInv.InvoiceID, 0) ELSE 0 END AS Invoice_ID, ISNULL(dbo.TimeEnt.TimeEntryInvNumber, 0) + ISNULL(dbo.GBAlloc.GBankAllocInfInvNumber, 0) + ISNULL(dbo.ARInv.ARInvoiceInvNumber, 0) 
 AS Invoice_Number, dbo.MattInf.MatterInfoFileDesc AS Matter_Description, dbo.TranIDX.MatterID AS Matter_ID, dbo.MattInf.MatterInfoMatterNum AS Matter_Number, LawInf_3.LawInfInitials AS Matter_Responsible_Initials, 
 LawInf_3.LawInfLawyerName AS Matter_Responsible_Name, LawInf_3.LawInfNickName AS Matter_Responsible_NickName, dbo.MattInf.MatterInfoStatus AS Matter_Status, CASE WHEN (dbo.TimeEnt.TimeEntryHoldFlag = 4) 
 THEN TimeEnt.TimeEntryAmount ELSE 0 END AS Never_Fees, CASE WHEN (len(dbo.TimeEnt.TimeEntryActualHours) <> 10) AND (dbo.TimeEnt.TimeEntryHoldFlag = 4) 
 THEN CAST(dbo.TimeEnt.TimeEntryActualHours / 3600.0 AS DECIMAL(5, 1)) ELSE 0 END AS Never_Hours, CASE WHEN (dbo.TimeEnt.TimeEntryHoldFlag = 2) 
 THEN dbo.TimeEnt.TimeEntryAmount ELSE 0 END AS No_Charge_Amount, CASE WHEN (dbo.TimeEnt.TimeEntryHoldFlag = 2) AND (len(dbo.TimeEnt.TimeEntryActualHours) <> 10) 
 THEN CAST(dbo.TimeEnt.TimeEntryActualHours / 3600.0 AS DECIMAL(5, 1)) ELSE 0 END AS No_Charge_Hours, CASE WHEN (dbo.TranIDX.TranIndexEntryType < 5) AND (dbo.TimeEnt.TimeEntryHoldFlag = 0) 
 THEN dbo.TimeEnt.TimeEntryAmount ELSE 0 END AS No_Hold_Amount, CASE WHEN (dbo.TimeEnt.TimeEntryHoldFlag = 0) AND (len(dbo.TimeEnt.TimeEntryActualHours) <> 10) 
 THEN CAST(dbo.TimeEnt.TimeEntryActualHours / 3600.0 AS DECIMAL(5, 1)) ELSE 0 END AS No_Hold_Hours, dbo.GBRcptA.GBankARRcptAllocPRID AS PRID, dbo.GBRcptA.GBankARRcptAllocInvID AS PRID_InvID, 
 ISNULL(dbo.GBRcptA.GBankARRcptAllocAmount, 0) AS Receipt_Value, CASE WHEN (TranIndexEntryType = 1105) THEN GBankAllocInfAmount ELSE 0 END AS Receipt_Beginning_Balance, 
 CASE WHEN (dbo.TranIDX.TranIndexEntryType = 2) AND (dbo.TaskList.TaskListCategory = 2000) THEN dbo.TimeEnt.TimeEntryAmount ELSE 0 END AS Non_Billable_Amount, CASE WHEN (dbo.TaskList.TaskListCategory = 2000) 
 AND (len(dbo.TimeEnt.TimeEntryActualHours) <> 10) THEN CAST(dbo.TimeEnt.TimeEntryActualHours / 3600.0 AS DECIMAL(5, 1)) ELSE 0 END AS Non_Billable_Hours, CASE WHEN (dbo.TranIDX.TranIndexEntryType = 1701) 
 THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END AS Sales_Tax_Expense, CASE WHEN (dbo.GBRcptA.GBankARRcptAllocPRID = 3) 
 THEN dbo.GBRcptA.GBankARRcptAllocAmount ELSE 0 END AS Sales_Tax_Expense_Receipt, CASE WHEN (dbo.TranIDX.TranIndexEntryType = 401) THEN dbo.TimeEnt.TimeEntryAmount ELSE 0 END AS Sales_Tax_Fee, 
 CASE WHEN (dbo.GBRcptA.GBankARRcptAllocPRID = 4) THEN dbo.GBRcptA.GBankARRcptAllocAmount ELSE 0 END AS Sales_Tax_Fees_Receipt, CASE WHEN (dbo.TranIDX.TranIndexEntryType = 1801) 
 THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END AS [Sales_Tax_Write-off], CASE WHEN (dbo.TimeEnt.TimeEntryHoldFlag = 2) AND (len(dbo.TimeEnt.TimeEntryActualHours) <> 10) 
 THEN CAST(dbo.TimeEnt.TimeEntryActualHours / 3600.0 AS DECIMAL(5, 1)) ELSE 0 END AS Show_Description_Hours_Only, CASE WHEN (dbo.TimeEnt.TimeEntryHoldFlag = 2) 
 THEN dbo.TimeEnt.TimeEntryAmount ELSE 0 END AS Show_Description_Only, dbo.TaskList.TaskListNickName AS Time_Code, dbo.TaskList.TaskListName AS Time_Code_Name, 
 dbo.TimeEnt.TimeEntryExplanation AS Time_Description, CASE WHEN (dbo.TranIDX.TranIndexEntryType = 1400) OR
 (dbo.TranIDX.TranIndexEntryType = 6500) OR
 (dbo.TranIDX.TranIndexEntryType = 1600) THEN 'E' ELSE '' END + CASE WHEN (dbo.TranIDX.TranIndexEntryType = 2) THEN 'T' ELSE '' END AS Time_Exp, CASE WHEN (dbo.TranIDX.TranIndexEntryType < 5) 
 THEN [TimeEntryAmount] ELSE 0 END AS Time_Value, ISNULL(CASE WHEN (dbo.GBRcptA.GBankARRcptAllocPRID > 6) THEN dbo.LawInf.LawInfClassID ELSE '' END, '') + ISNULL(LawInf_1.LawInfClassID, '') 
 AS Timekeeper_Class, CASE WHEN (dbo.GBRcptA.GBankARRcptAllocPRID > 6) THEN dbo.GBRcptA.GBankARRcptAllocAmount ELSE 0 END AS Timekeeper_Collected_Value, 
 ISNULL(CASE WHEN (dbo.GBRcptA.GBankARRcptAllocPRID > 6) THEN dbo.LawInf.LawyerID ELSE '' END, 0) + ISNULL(dbo.TimeEnt.LawyerID, 0) AS Timekeeper_ID, 
 ISNULL(CASE WHEN (dbo.GBRcptA.GBankARRcptAllocPRID > 6) THEN dbo.LawInf.LawInfInitials ELSE '' END, '') + ISNULL(LawInf_1.LawInfInitials, '') AS Timekeeper_Initials, 
 ISNULL(CASE WHEN (dbo.GBRcptA.GBankARRcptAllocPRID > 6) THEN dbo.LawInf.LawInfLawyerName ELSE '' END, '') + ISNULL(LawInf_1.LawInfLawyerName, '') AS Timekeeper_Name, 
 ISNULL(CASE WHEN (dbo.GBRcptA.GBankARRcptAllocPRID > 6) THEN dbo.LawInf.LawInfNickName ELSE '' END, '') + ISNULL(LawInf_1.LawInfNickName, '') AS Timekeeper_Nickname, 
 dbo.TranIDX.TranIndexStatus AS Transaction_Status, dbo.TranIDX.TranIndexEntryType AS Transaction_Type, dbo.GBRcptA.GBankARRcptAllocCheckID, dbo.ARInv.ARInvoiceInterestRate AS Interest_Rate, 
 dbo.MattBal.MatterInfoTotRcpts - dbo.MattBal.MatterInfoBilledRcpts AS Retainer_Balance, dbo.MattBal.MatterInfoBilledFees + dbo.MattBal.MatterInfoBilledDisbs AS Total_Billed, dbo.MattBal.MatterInfoARBal AS AR_Balance, 
 CASE WHEN (MatterInfoLastRcptDate > 0) THEN CONVERT(DATETIME, CONVERT(CHAR(8), MatterInfoLastRcptDate)) END AS Last_Receipt_Date, CASE WHEN (TranIndexEntryType = 3073) 
 THEN ARInvoiceFees ELSE 0 END AS Original_Billed_Fees, CASE WHEN (TranIndexEntryType = 3073) THEN ARInvoiceDisbs ELSE 0 END AS Original_Billed_Disbs, CASE WHEN (TranIndexEntryType = 3073) 
 THEN ARInvoiceFees ELSE 0 END + CASE WHEN (TranIndexEntryType = 3073) THEN ARInvoiceDisbs ELSE 0 END AS Original_Billed_Amount, 
 dbo.MattBal.MatterInfoTotRcpts - dbo.MattBal.MatterInfoBilledRcpts - dbo.MattBal.MatterInfoARBal AS RetainerLessAR, ISNULL(dbo.TimeEnt.TimeEntryActualHours, 0) + ISNULL(dbo.TimeEnt.TimeEntryAmount, 0) 
 + ISNULL(dbo.GBAlloc.GBankAllocInfAmount, 0) + ISNULL(dbo.ARInv.ARInvoiceHours, 0) + ISNULL(dbo.ARInv.ARInvoiceFees, 0) + ISNULL(dbo.ARInv.ARInvoiceDisbs, 0) + ISNULL(dbo.GBRcptA.GBankARRcptAllocAmount, 0) 
 + ISNULL(dbo.MattBal.MatterInfoARBal, 0) + ISNULL(dbo.MattBal.MatterInfoTotFees, 0) + ISNULL(dbo.MattBal.MatterInfoTotDisbs, 0) + ISNULL(dbo.MattBal.MatterInfoTotRcpts, 0) AS Qualifier, dbo.TranIDX.TranIndexEntryType, 
 dbo.GBAlloc.GBankAllocInfEntryType, dbo.GBAlloc.GBankAllocInfGSTCat, dbo.GBAlloc.GBankAllocInfInvID, dbo.GBAlloc.GBankAllocInfCheckID, dbo.MattInf.ClientInfoClientID
FROM dbo.TaskList RIGHT OUTER JOIN
 dbo.ARInv LEFT OUTER JOIN
 dbo.GBRcptA ON dbo.ARInv.InvoiceID = dbo.GBRcptA.GBankARRcptAllocInvID RIGHT OUTER JOIN
 dbo.TimeEnt RIGHT OUTER JOIN
 dbo.ActCode RIGHT OUTER JOIN
 dbo.GLAcct RIGHT OUTER JOIN
 dbo.TranIDX LEFT OUTER JOIN
 dbo.GBAlloc ON dbo.TranIDX.TranIndexSequenceID = dbo.GBAlloc.GBankAllocInfAllocID ON dbo.GLAcct.GLAcctID = dbo.GBAlloc.GBankAllocInfGLID ON dbo.ActCode.ActivityCodesID = dbo.GBAlloc.GBankAllocInfActivityID ON 
 dbo.TimeEnt.EntryID = dbo.TranIDX.TranIndexSequenceID ON dbo.ARInv.InvoiceID = dbo.TranIDX.TranIndexSequenceID LEFT OUTER JOIN
 dbo.LawInf AS LawInf_1 ON dbo.TimeEnt.LawyerID = LawInf_1.LawyerID ON dbo.TaskList.TaskListID = dbo.TimeEnt.AreaOfLawID FULL OUTER JOIN
 dbo.LawInf FULL OUTER JOIN
 dbo.PKINT ON dbo.LawInf.LawyerID = dbo.PKINT.B ON dbo.GBRcptA.GBankARRcptAllocPRID = dbo.PKINT.A FULL OUTER JOIN
 dbo.LawInf AS LawInf_3 RIGHT OUTER JOIN
 dbo.Contact INNER JOIN
 dbo.MattBal INNER JOIN
 dbo.MattInf ON dbo.MattBal.MatterID = dbo.MattInf.MatterID INNER JOIN
 dbo.AddrInf ON dbo.MattInf.MatterInfoBillAddID = dbo.AddrInf.AddressID ON dbo.Contact.ContactID = dbo.MattInf.ClientInfoClientID ON LawInf_3.LawyerID = dbo.MattInf.MatterInfoRespLwyr LEFT OUTER JOIN
 dbo.AreaLaw ON dbo.MattInf.MatterInfoTypeofLaw = dbo.AreaLaw.AreaOfLawID ON dbo.TranIDX.MatterID = dbo.MattInf.MatterID
WHERE (dbo.TranIDX.TranIndexEntryType <> 201) AND (ISNULL(dbo.TranIDX.TranIndexStatus, 0) + ISNULL(dbo.GBRcptA.GBankARRcptAllocStatus, 0) = 0) AND (ISNULL(dbo.TimeEnt.TimeEntryActualHours, 0) 
 + ISNULL(dbo.TimeEnt.TimeEntryAmount, 0) + ISNULL(dbo.GBAlloc.GBankAllocInfAmount, 0) + ISNULL(dbo.ARInv.ARInvoiceHours, 0) + ISNULL(dbo.ARInv.ARInvoiceFees, 0) + ISNULL(dbo.ARInv.ARInvoiceDisbs, 0) 
 + ISNULL(dbo.GBRcptA.GBankARRcptAllocAmount, 0) + ISNULL(dbo.MattBal.MatterInfoARBal, 0) + ISNULL(dbo.MattBal.MatterInfoTotFees, 0) + ISNULL(dbo.MattBal.MatterInfoTotDisbs, 0) 
 + ISNULL(dbo.MattBal.MatterInfoTotRcpts, 0) <> 0)

GO


IF object_ID(N'[dbo].[015_StatementGroup]') IS NOT NULL 
           DROP VIEW [dbo].[015_StatementGroup]
GO

-- 015_StatementGroup
CREATE   VIEW dbo.[015_StatementGroup] AS
SELECT * FROM dbo.vw_Adapter_StatementGroup;

GO


IF object_ID(N'[dbo].[Zzzz_vTrustTransactions]') IS NOT NULL 
           DROP VIEW [dbo].[Zzzz_vTrustTransactions]
GO

CREATE   VIEW [dbo].[Zzzz_vTrustTransactions]
AS
SELECT TOP (100) PERCENT CASE WHEN (isnull(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoFirst)), '') = '') THEN isnull(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoLastName)), '') 
 ELSE dbo.ADDRINF.AddressInfoFirst END + ISNULL(CASE WHEN (CASE WHEN (isnull(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoFirst)), '') = '') THEN isnull(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoLastName)), '') 
 ELSE dbo.ADDRINF.AddressInfoFirst END = '') THEN ISNULL(RTRIM(LTRIM(dbo.AddrInf.AddressInfoCompany)), '') END, '') AS [First Name], CASE WHEN (isnull(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoFirst)), '') 
 = '') THEN '' ELSE isnull(dbo.ADDRINF.AddressInfoLastName, '') END AS [Last Name], dbo.MattInf.MatterInfoMatterNum AS [Matter Number], ISNULL(RTRIM(LTRIM(dbo.MattInf.MatterInfoFileDesc)), '') 
 AS [Matter Name], dbo.TranIDX.TranIndexEntryType, CASE WHEN (TranIndexEntryType = 2051) THEN TBankAllocInfoAmount ELSE 0 END AS [Trust Bank Opening Balance], 
 CASE WHEN (TranIndexEntryType = 2049) OR
 (TranIndexEntryType = 2053) THEN TBankAllocInfoAmount * - 1 ELSE TBankAllocInfoAmount END AS Amount, CASE WHEN (TranIndexEntryType = 2049) OR
 (TranIndexEntryType = 2053) THEN TBankAllocInfoAmount * - 1 ELSE 0 END AS [Trust Check], CASE WHEN (TranIndexEntryType = 2050) THEN TBankAllocInfoAmount ELSE 0 END AS [Trust Receipt], 
 --CONVERT(DATETIME, CONVERT(CHAR(8), dbo.TranIDX.TranIndexDate)) AS [Trust Date],
 CASE WHEN ISDATE(dbo.TranIDX.TranIndexDate)=1 THEN CONVERT(DATETIME, CONVERT(CHAR(8), dbo.TranIDX.TranIndexDate)) ELSE '' END AS [Trust Date] 
 , dbo.TranIDX.TranIndexStatus, dbo.TBAcctI.TBankAcctInfNickName, dbo.TBAcctI.TBankAcctInfGLAccountID, 
 dbo.TBAcctI.TBankAcctInfBank, CASE WHEN (dbo.MattInf.MatterInfoStatus = 0) AND (dbo.MattInf.MatterInfoCreditHold = 0) THEN 'ACTIVE' ELSE 'INACTIVE' END AS [Matter Status], dbo.GLAcct.GLAccountNickName, 
 dbo.GLAcct.GLAccountAcctName, dbo.TranIDX.TranIndexDate, dbo.TranIDX.MatterID
  ,TBComm.TBankCommInfCheck as [Che#/Rec#]
 ,TBComm.TBankCommInfPaidTo
 ,ISNULL(dbo.ActCode.ActivityCodesName, N'') + ISNULL(dbo.TBAlloc.TBankAllocInfExplanation, N'') AS Memo
FROM dbo.MattInf INNER JOIN
 dbo.TranIDX ON dbo.MattInf.MatterID = dbo.TranIDX.MatterID INNER JOIN
 dbo.TBAlloc ON dbo.TranIDX.TranIndexSequenceID = dbo.TBAlloc.TBankAllocInfAllocID INNER JOIN
 dbo.TBComm ON dbo.TBAlloc.TBankAllocInfoCheckID = dbo.TBComm.TBankCommInfSequenceID INNER JOIN
 dbo.TBAcctI ON dbo.TBComm.TBankCommInfAccountID = dbo.TBAcctI.TBankAcctInfBankAccountID INNER JOIN
 dbo.GLAcct ON dbo.TBAcctI.TBankAcctInfGLAccountID = dbo.GLAcct.GLAcctID LEFT OUTER JOIN
 dbo.AddrInf ON dbo.MattInf.MatterInfoBillAddID = dbo.AddrInf.AddressID
 LEFT OUTER JOIN dbo.ActCode ON dbo.TBAlloc.TBankAllocInfActivityID = dbo.ActCode.[ActivityCodesID ]
WHERE (dbo.TranIDX.TranIndexEntryType BETWEEN 2049 AND 2053 OR
 dbo.TranIDX.TranIndexEntryType = 2400) AND (dbo.TranIDX.TranIndexStatus = 0) AND (CASE WHEN (TranIndexEntryType = 2049) OR
 (TranIndexEntryType = 2053) THEN TBankAllocInfoAmount * - 1 ELSE TBankAllocInfoAmount END <> 0)

GO


IF object_ID(N'[dbo].[016_AccountsPayable]') IS NOT NULL 
           DROP VIEW [dbo].[016_AccountsPayable]
GO

-- 016_AccountsPayable
CREATE   VIEW dbo.[016_AccountsPayable] AS
SELECT * FROM dbo.vw_Adapter_AccountsPayable;

GO


IF object_ID(N'[dbo].[Zzzz_vView_AP_All_Invoices_Breakup_With_Description_Payment_Listing]') IS NOT NULL 
           DROP VIEW [dbo].[Zzzz_vView_AP_All_Invoices_Breakup_With_Description_Payment_Listing]
GO

CREATE   VIEW [dbo].[Zzzz_vView_AP_All_Invoices_Breakup_With_Description_Payment_Listing]
AS
SELECT DISTINCT LTRIM(RTRIM(APVendLi.APVendorListNickName)) AS Vendor_Id  
, LTRIM(RTRIM(APVendLi.APVendorListSortName)) AS Vendor_Name  
, APInv.APInvoiceEntryDate AS Invoice_Date  
, APInv.APInvoiceDueDate AS Due_Date  
, APInv.APInvoiceInvNumr AS Invoice_Number  
, LTRIM(RTRIM(APInv.APInvoiceExpl)) AS [Description]  
, APInv.APInvoiceTotDisc As Discount_Amount  
, CONVERT(NVARCHAR(MAX),(CASE WHEN CONVERT(decimal(18,2),APInv.APInvoiceTotPaid) = CONVERT(decimal(18,2),0) THEN '' ELSE GBComm.GBankCommInfAccountID END)) AS BANK  
, CONVERT(NVARCHAR(MAX),(CASE WHEN CONVERT(decimal(18,2),APInv.APInvoiceTotPaid) = CONVERT(decimal(18,2),0) THEN '' ELSE GBAcctI.GBankAcctInfNickName END)) AS Bank_Name  
, CONVERT(NVARCHAR(MAX),(CASE WHEN CONVERT(decimal(18,2),APInv.APInvoiceTotPaid) = CONVERT(decimal(18,2),0) THEN '' ELSE GBComm.GBankCommInfDate END)) As Date_Paid  
, APInv.APInvoiceTotPaid AS Amount_Paid  
, CONVERT(NVARCHAR(MAX),(CASE WHEN CONVERT(decimal(18,2),APInv.APInvoiceTotPaid) = CONVERT(decimal(18,2),0) THEN '' ELSE GBComm.GBankCommInfCheck END)) AS Check_Number
, '' AS [User_Id]  
, CONVERT(decimal(18,2),APInv.APInvoiceTotBasePST) + CONVERT(decimal(18,2),APInv.APInvoiceTotGST) - CONVERT(decimal(18,2),APInv.APInvoiceTotDisc) - CONVERT(decimal(18,2),APInv.APInvoiceTotPaid) AS Balance
, APInv.APInvoiceID AS EntryID
, APInv.APInvoiceTotBasePST
, APInv.APInvoiceTotGST
, APInv.APInvoiceTotDisc
, APInv.APInvoiceTotPaid
, (CASE WHEN CONVERT(decimal(18,2),APInv.APInvoiceTotPaid) = CONVERT(decimal(18,2),0) THEN '' ELSE GBComm.GBankCommInfDate END) AS Payment_Date
----, GBRcptA.GBankARRcptAllocAmount AS Paid_Amount
, (CASE WHEN CONVERT(decimal(18,2),APInv.APInvoiceTotPaid) = CONVERT(decimal(18,2),0) THEN CONVERT(decimal(18,2),0) ELSE (CASE WHEN GBComm.GBankCommInfAmount<0 THEN -GBAlloc.GBankAllocInfAmount ELSE GBAlloc.GBankAllocInfAmount END) END) AS Paid_Amount
, (CASE WHEN CONVERT(decimal(18,2),APInv.APInvoiceTotPaid) = CONVERT(decimal(18,2),0) THEN '' ELSE LTRIM(RTRIM(GBAcctI.GBankAcctInfBank)) END) AS Bank_Name_Info  
, (CASE WHEN CONVERT(decimal(18,2),APInv.APInvoiceTotPaid) = CONVERT(decimal(18,2),0) THEN '' ELSE LTRIM(RTRIM(GLAcct.GLAcctID)) END) AS GLAcctID
, (CASE WHEN CONVERT(decimal(18,2),APInv.APInvoiceTotPaid) = CONVERT(decimal(18,2),0) THEN '' ELSE LTRIM(RTRIM(GLAcct.GLAccountNickName)) END) AS GLAccountNickName
, APInv.APInvoiceVendorID

FROM APInv 
LEFT OUTER JOIN GBAlloc ON GBAlloc.GBankAllocInfCheckID = APInv.APInvoiceID
LEFT OUTER JOIN (SELECT * FROM GBRcptA 
INNER JOIN GBComm ON GBComm.GBankCommInfID = GBRcptA.GBankARRcptAllocCheckID AND GBComm.GBankCommInfStatus=0) AS GBComm ON APInv.APInvoiceID = GBComm.GBankARRcptAllocInvID
LEFT OUTER JOIN GLAcct ON GLAcct.GLAcctID = GBAlloc.GBankAllocInfGLID
INNER JOIN APVendLi ON APVendLi.APVendorListID = APInv.APInvoiceVendorID
LEFT OUTER JOIN GBAcctI ON GBComm.GBankCommInfAccountID = GBAcctI.GBankAcctInfBankAccountID

WHERE 0=0
AND APInv.APInvoiceStatus=0

GO


IF object_ID(N'[dbo].[017_TrustAndRetainer]') IS NOT NULL 
           DROP VIEW [dbo].[017_TrustAndRetainer]
GO

-- 017_TrustAndRetainer
CREATE   VIEW dbo.[017_TrustAndRetainer] AS
SELECT * FROM dbo.vw_Adapter_TrustAndRetainer;

GO


IF object_ID(N'[dbo].[Zzzz_vView_AP_All_Invoices_Paid_And_UnPaid]') IS NOT NULL 
           DROP VIEW [dbo].[Zzzz_vView_AP_All_Invoices_Paid_And_UnPaid]
GO

CREATE   VIEW [dbo].[Zzzz_vView_AP_All_Invoices_Paid_And_UnPaid]
AS
SELECT DISTINCT APVendLi.APVendorListNickName AS Vendor_Id  
, LTRIM(RTRIM(APVendLi.APVendorListSortName)) AS Vendor_Name  
, APInv.APInvoiceEntryDate AS Invoice_Date  
, APInv.APInvoiceDueDate AS Due_Date  
, APInv.APInvoiceID AS InvoiceID_Or_EntryID
, APInv.APInvoiceInvNumr AS Invoice_Number  
, LTRIM(RTRIM(APInv.APInvoiceExpl)) AS [Description]  
, APInv.APInvoiceTotDisc As Discount_Amount  
--, '' AS BANK  
--, '' AS Bank_Name  
--, '' As Date_Paid  
, APInv.APInvoiceTotPaid AS Amount_Paid  
--, '' AS Check_Number
--, '' AS [User_Id]  
, CONVERT(decimal(18,2),APInv.APInvoiceTotBasePST) + CONVERT(decimal(18,2),APInv.APInvoiceTotGST) - CONVERT(decimal(18,2),APInv.APInvoiceTotDisc) - CONVERT(decimal(18,2),APInv.APInvoiceTotPaid) AS Balance
, APInv.APInvoiceTotBasePST
, APInv.APInvoiceTotGST
, APInv.APInvoiceTotDisc
, APInv.APInvoiceTotPaid
, APInv.APInvoiceVendorID

FROM APInv 
INNER JOIN APVendLi ON APVendLi.APVendorListID = APInv.APInvoiceVendorID
--LEFT OUTER JOIN GBRcptA ON APInv.APInvoiceID = GBRcptA.GBankARRcptAllocInvID
--LEFT OUTER JOIN GBAlloc ON GBRcptA.GBankARRcptAllocCheckID = GBAlloc.GBankAllocInfCheckID
----LEFT OUTER JOIN TranIDX ON TranIDX.TranIndexSequenceID = GBAlloc.GBankAllocInfAllocID
--LEFT OUTER JOIN GBComm ON GBComm.GBankCommInfID = GBAlloc.GBankAllocInfCheckID
--LEFT OUTER JOIN GBAcctI ON GBComm.GBankCommInfAccountID = GBAcctI.GBankAcctInfBankAccountID

WHERE 0=0
AND APInv.APInvoiceStatus=0


GO


IF object_ID(N'[dbo].[Zzzz_vView_Retainers]') IS NOT NULL 
           DROP VIEW [dbo].[Zzzz_vView_Retainers]
GO

CREATE   VIEW [dbo].[Zzzz_vView_Retainers]
as
select MattInf.ClientInfoClientID AS [ClientID]
,MattInf.MatterInfoOpenDate AS [MatterOpenDate]
--,GBComm.GBankCommInfDate as RetainerDate
,sum(GBankAllocInfAmount) as [RetainerAmount]
,LTRIM(RTRIM(MattInf.MatterInfoMatterNum)) as [MatterNumber]
,MattInf.MatterID as [MatterID]
,GBAlloc.GBankAllocInfEntryType as [EntryType]
,CASE WHEN (dbo.MattInf.MatterInfoStatus = 0) AND (dbo.MattInf.MatterInfoCreditHold in (0,1,2,3))
THEN 'ACTIVE' ELSE 'INACTIVE' END AS [MatterStatus]
from GBAlloc 
left outer join MattInf on MattInf.MatterID=GBAlloc.MatterID
--left outer join GBComm on GBComm.GBankCommInfID= GBAlloc.GBankAllocInfCheckID
where GBAlloc.GBankAllocInfStatus=0 
and GBAlloc.GBankAllocInfEntryType in (1102,1104) --Retainers
and GBAlloc.Gbankallocinfinvnumber=0
--and (MattInf.MatterInfoStatus = 0) AND (dbo.MattInf.MatterInfoCreditHold in (0,1,2,3))
AND GBAlloc.MatterID IS NOT NULL
and GBAlloc.MatterID<>'0'
group by MattInf.ClientInfoClientID
,MattInf.MatterInfoOpenDate
--,GBComm.GBankCommInfDate
,MattInf.MatterInfoMatterNum
,MattInf.MatterID
,GBAlloc.MatterID
,GBAlloc.GBankAllocInfEntryType
,dbo.MattInf.MatterInfoStatus 
,dbo.MattInf.MatterInfoCreditHold
HAVING sum(GBankAllocInfAmount)>0

GO


IF object_ID(N'[dbo].[vMatter]') IS NOT NULL 
           DROP VIEW [dbo].[vMatter]
GO
CREATE VIEW "vMatter" AS SELECT MatterInfoStatus, MatterID, MatterInfoRespLwyr, MatterInfoMatterNum, MattInf.ClientInfoClientID  AS MI_ClientInfoClientID, MatterInfoMajorClientID, MatterInfoSortName, MatterInfoBillAddID, MatterInfoBillAddID2, MatterInfoBillAddID3, MatterInfoBillAddID4, MatterInfoBillAddID5, MatterInfoSecretaryID, MatterInfoOpenDate, MatterInfoGSTFees, MatterInfoGSTDisbs, MatterInfoSalesTaxFees, MatterInfoSalesTaxDisbs, MatterInfoTransactionChange, MatterInfoTransactionNew, MatterInfoAutoTransferTrust, MatterInfoTypeofLaw, MatterInfoDefRateType, MatterInfoDefRateAmt, MatterInfoRefLwyr, MatterInfoAmtQuoted, MatterInfoBudgetFees, MatterInfoBudgetDisbs, MatterInfoCreditHold, MatterInfoTrustHold, MatterInfoActiveMatter, MatterInfoFormatFile, MatterInfoBillFreq, MatterInfoFeeDiscSrchg, MatterInfoFeeDiscSrchgPct, MatterInfoFeeDiscSrchgDesc, MatterInfoDisbDiscSrchg, MatterInfoDisbDiscSrchgPct, MatterInfoDisbDiscSrchgDesc, MatterInfoCntngMatt, MatterInfoCntngPct, MatterInfoProdRmndr, MatterInfoSOAFormat, MatterInfoChargeInt, MatterInfoUseDefIntRate, MatterInfoIntRate, MatterInfoAutoFeeAlloc, MatterInfoDefGSTCat, MatterInfoUseTaskBill, MatterInfoTaskListToUse, MatterInfoReferredByType, MatterInfoDestroyDate, MatterInfoSpareLong1, MatterInfoSpareLong2, MatterInfoSpareDouble, MatterInfoFlags, MatterInfoHasTaskQuoted, MatterInfoQuotedType, MatterInfoAutoChrgType, MatterInfoAutoChrgExplCode, MatterInfoAutoChrgGLAcct, MatterInfoAutoChrgAmount,  ClientInfoStatus, ClntInf.ClientInfoClientID AS CI_ClientInfoClientID, ClientInfoClientNum, ClntInf.PersonID AS CI_PersonID, ClientInfoMajorClient, ClientInfoFlags, LawyerID, ClientInfoMatterBase, ClientInfoMatterExt, ClientInfoSortName, ClientInfoTransactionChange, ClientInfoTransactionNew, ClientInfoLinkHostID, ClientInfoExtra1, ClientInfoExtra2, ClientInfoDisplayAs, ClientInfoSecondaryPersonID, AddressInfoStatus, AddrInf.AddressID AS AI_AddressID, AddressInfoAddrType, AddressInfoAddrGroup, AddressInfoLastName, AddressInfoTitle, AddressInfoFirst, AddressInfoMiddle, AddressInfoSuffix, AddressInfoAttLast, AddressInfoAttPosition, AddressInfoAddrLine1, AddressInfoAddrLine2, AddressInfoCompany, AddressInfoCity, AddressInfoProv, AddressInfoCode, AddressInfoCountry, AddressInfoBusPhone, AddressInfoHomePhone, AddressInfoFaxPhone, AddressInfoHomeFaxPhone, AddressInfoCellPhone, AddressInfoCarPhone, AddressInfoPager, AddressInfoInternetAddr, AddressInfoHomeEmail, AddressInfoWebPage, AddressInfoExtra,AddressInfoAlias, MatterInfoReferredBy, MatterInfoFileLocation, MatterInfoCrossReference, MatterInfoCourtIDNumber, MatterInfoJurisdiction, MatterInfoJudge, MatterInfoSpareString, MatterInfoFileDesc, MatterInfoCaseNotes, MatterInfoCollectionNotes, MatterInfoDocumentPath, MatterInfoInterestSettings, MatterInfoUKLegalAid, MatterInfoAutoChrgExpl, MatterInfoExtraCaseNote1, MatterInfoExtraCaseNote2, MatterInfoExtraCaseNote3, MatterInfoExtraCaseNote4, MatterInfoExtraCaseNote5, MatterInfoExtraCaseNote6, MatterInfoExtraCollectNote1, MatterInfoExtraCollectNote2, MatterInfoExtraCollectNote3, MatterInfoExtraCollectNote4, MatterInfoExtraCollectNote5, MatterInfoExtraCollectNote6, MatterInfoQuickBooksID, ClientInfoDocumentPath, ClientInfoClientDefault, ClientInfoStrExtra1  FROM MattInf JOIN  ClntInf ON MattInf.ClientInfoClientID = ClntInf.ClientInfoClientID INNER JOIN Person ON ClntInf.PersonID = Person.PersonInfoID INNER JOIN AddrInf ON Person.PersonInfoMainAddressID = AddrInf.AddressID
GO


IF object_ID(N'[dbo].[vClient]') IS NOT NULL 
           DROP VIEW [dbo].[vClient]
GO
CREATE VIEW "vClient" AS SELECT                                  ClientInfoStatus, ClntInf.ClientInfoClientID AS CI_ClientInfoClientID, ClientInfoClientNum, ClntInf.PersonID AS CI_PersonID, ClientInfoMajorClient, ClientInfoFlags, LawyerID, ClientInfoMatterBase, ClientInfoMatterExt, ClientInfoSortName, ClientInfoTransactionChange, ClientInfoTransactionNew, ClientInfoLinkHostID, ClientInfoExtra1, ClientInfoExtra2, ClientInfoDisplayAs, ClientInfoSecondaryPersonID,                                 PersonInfoStatus, PersonInfoID, PersonInfoSortName, PersonInfoType, PersonInfoFlags, PersonInfoExtra1, PersonInfoExtra2, PersonInfoExtra3, PersonInfoMainAddressID, PersonInfoMainAddressType, PersonInfoAddressID2, PersonInfoAddress2Type, PersonInfoAddressID3, PersonInfoAddress3Type, PersonInfoAddressID4, PersonInfoAddress4Type, PersonInfoQuickBooksID,                                  AddressInfoStatus, AddrInf.AddressID AS AI_AddressID, AddressInfoAddrType, AddressInfoAddrGroup, AddressInfoLastName, AddressInfoTitle, AddressInfoFirst, AddressInfoMiddle, AddressInfoSuffix, AddressInfoAttLast, AddressInfoAttPosition, AddressInfoAddrLine1, AddressInfoAddrLine2, AddressInfoCompany, AddressInfoCity, AddressInfoProv, AddressInfoCode, AddressInfoCountry, AddressInfoBusPhone, AddressInfoHomePhone, AddressInfoFaxPhone, AddressInfoHomeFaxPhone, AddressInfoCellPhone, AddressInfoCarPhone, AddressInfoPager, AddressInfoInternetAddr, AddressInfoHomeEmail, AddressInfoWebPage, AddressInfoExtra, AddressInfoAlias, ClientInfoDocumentPath, ClientInfoClientDefault, ClientInfoStrExtra1                                  FROM ClntInf INNER JOIN Person ON ClntInf.PersonID = Person.PersonInfoID INNER JOIN AddrInf ON Person.PersonInfoMainAddressID = AddrInf.AddressID
GO


IF object_ID(N'[dbo].[01_Contact]') IS NOT NULL 
           DROP VIEW [dbo].[01_Contact]
GO

CREATE   VIEW [dbo].[01_Contact]
AS
SELECT LTRIM(RTRIM(CASE WHEN (CASE WHEN (ISNULL(dbo.ClntInf.ClientInfoClientNum, '') > '') THEN 'Client' ELSE ISNULL(RTRIM(LTRIM(CtctType.CtctTypeDescription)), '') END = '') 
 THEN 'Other' ELSE CASE WHEN (ISNULL(dbo.ClntInf.ClientInfoClientNum, '') > '') THEN 'Client' ELSE ISNULL(RTRIM(LTRIM(CtctType.CtctTypeDescription)), '') END END)) AS [Contact Type]
 ,'' as [Primary Name]
 ,(CASE WHEN isnull(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoFirst)), '')='' AND isnull(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoLastName)), '')<>'' THEN isnull(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoLastName)), '') 
       WHEN isnull(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoFirst)), '')='' AND isnull(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoLastName)), '')='' AND ISNULL(ISNULL(LTRIM(RTRIM(dbo.ADDRINF.AddressInfoCompany)),dbo.Contact.ContactFirmName ),'') <> '' THEN ISNULL(ISNULL(LTRIM(RTRIM(dbo.ADDRINF.AddressInfoCompany)),dbo.Contact.ContactFirmName ),'')
	   ELSE isnull(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoFirst)), '') END) AS [First Name]
  , isnull(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoLastName)), '') AS [Last Name]
 , ISNULL(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoCompany)),dbo.Contact.ContactFirmName ) AS [Company (Entity)]
  , CASE WHEN (ISNULL(ISNULL(LTRIM(RTRIM(dbo.ADDRINF.AddressInfoCompany)), dbo.Contact.ContactFirmName),'') <> '') AND (ISNULL(dbo.AddrInf.AddressInfoLastName,'') <> '') AND (ISNULL(dbo.AddrInf.AddressInfoFirst,'') <> '')
	THEN ISNULL(ISNULL(LTRIM(RTRIM(dbo.ADDRINF.AddressInfoCompany)),dbo.Contact.ContactFirmName ),'') + ' - ' + dbo.ADDRINF.AddressInfoLastName + ', ' + dbo.ADDRINF.AddressInfoFirst
   WHEN (ISNULL(ISNULL(LTRIM(RTRIM(dbo.ADDRINF.AddressInfoCompany)),dbo.Contact.ContactFirmName ),'') <> '') AND (ISNULL(dbo.AddrInf.AddressInfoLastName,'') <> '') AND (ISNULL(dbo.AddrInf.AddressInfoFirst,'') = '')
	THEN CASE WHEN ISNULL(ISNULL(LTRIM(RTRIM(dbo.ADDRINF.AddressInfoCompany)),dbo.Contact.ContactFirmName ),'')=dbo.ADDRINF.AddressInfoLastName THEN dbo.ADDRINF.AddressInfoLastName ELSE ISNULL(ISNULL(LTRIM(RTRIM(dbo.ADDRINF.AddressInfoCompany)),dbo.Contact.ContactFirmName ),'') + '-' + dbo.ADDRINF.AddressInfoLastName END
   WHEN (ISNULL(ISNULL(LTRIM(RTRIM(dbo.ADDRINF.AddressInfoCompany)),dbo.Contact.ContactFirmName ),'') <> '') AND (ISNULL(dbo.AddrInf.AddressInfoLastName,'') = '') AND (ISNULL(dbo.AddrInf.AddressInfoFirst,'') <> '')
	THEN CASE WHEN ISNULL(ISNULL(LTRIM(RTRIM(dbo.ADDRINF.AddressInfoCompany)),dbo.Contact.ContactFirmName ),'')=dbo.ADDRINF.AddressInfoFirst THEN dbo.ADDRINF.AddressInfoFirst ELSE ISNULL(ISNULL(LTRIM(RTRIM(dbo.ADDRINF.AddressInfoCompany)),dbo.Contact.ContactFirmName ),'') + '-' + dbo.ADDRINF.AddressInfoFirst END
   WHEN (ISNULL(ISNULL(LTRIM(RTRIM(dbo.ADDRINF.AddressInfoCompany)), dbo.Contact.ContactFirmName),'') = '') AND (ISNULL(dbo.AddrInf.AddressInfoLastName,'') <> ' ') AND (ISNULL(dbo.AddrInf.AddressInfoFirst,'') <> '')
	THEN dbo.ADDRINF.AddressInfoLastName + ', ' + dbo.ADDRINF.AddressInfoFirst
   WHEN (ISNULL(ISNULL(LTRIM(RTRIM(dbo.ADDRINF.AddressInfoCompany)),dbo.Contact.ContactFirmName ),'') = '') AND (ISNULL(dbo.AddrInf.AddressInfoLastName,'') = '') AND (ISNULL(dbo.AddrInf.AddressInfoFirst,'') <> '')
	THEN dbo.ADDRINF.AddressInfoFirst
  WHEN (ISNULL(ISNULL(LTRIM(RTRIM(dbo.ADDRINF.AddressInfoCompany)), dbo.Contact.ContactFirmName),'') = '') AND (ISNULL(dbo.AddrInf.AddressInfoLastName,'') <> '') AND (ISNULL(dbo.AddrInf.AddressInfoFirst,'') = '')
	THEN dbo.AddrInf.AddressInfoLastName
  WHEN (ISNULL(ISNULL(LTRIM(RTRIM(dbo.ADDRINF.AddressInfoCompany)),dbo.Contact.ContactFirmName ),'') <> '') AND (ISNULL(dbo.AddrInf.AddressInfoLastName,'') = '') AND (ISNULL(dbo.AddrInf.AddressInfoFirst,'') = '')
	THEN ISNULL(ISNULL(LTRIM(RTRIM(dbo.ADDRINF.AddressInfoCompany)), dbo.Contact.ContactFirmName),'')
	ELSE '' END
	AS [Display-Name]
 , LTRIM(RTRIM(ISNULL(dbo.ClntInf.ClientInfoClientNum, ''))) AS [Client Number], 
 CASE WHEN (dbo.ClntInf.ClientInfoStatus = 0) THEN 'ACTIVE' ELSE 'INACTIVE' END AS [Status]
 ,ISNULL(RTRIM(LTRIM(dbo.AddrInf.AddressInfoBusPhone)), '') AS [Work Phone]
 , ISNULL(RTRIM(LTRIM(dbo.AddrInf.AddressInfoCellPhone)), '') AS [Cell Phone]
 , ISNULL(RTRIM(LTRIM(dbo.AddrInf.AddressInfoInternetAddr)), '')  AS [Email Address]
 , ISNULL(RTRIM(LTRIM(dbo.AddrInf.AddressInfoAddrLine1)), '') AS Address1
 , ISNULL(RTRIM(LTRIM(dbo.AddrInf.AddressInfoAddrLine2)), '') AS Address2
 , ISNULL(RTRIM(LTRIM(dbo.AddrInf.AddressInfoCity)), '')  AS City
 , ISNULL(RTRIM(LTRIM(dbo.AddrInf.AddressInfoProv)), '') AS State
 , ISNULL(RTRIM(LTRIM(dbo.AddrInf.AddressInfoCode)), '') AS Zip
 , ISNULL(RTRIM(LTRIM(dbo.AddrInf.AddressInfoCountry)), '') AS Country, 
 ISNULL(RTRIM(LTRIM(dbo.Contact.ContactNotes)), '') AS Notes
 , LTRIM(RTRIM(ISNULL(dbo.AddrInf.AddressInfoHomePhone, ''))) AS [Home-Phone]
 , LTRIM(RTRIM(ISNULL(dbo.AddrInf.AddressInfoFaxPhone, ''))) AS Fax
 ,'' as [Contact Is An Entity]
 , dbo.Contact.ContactID AS [Contact-Key (Do not change)] 
 , isnull(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoMiddle)), '') AS MiddleName
, RTRIM(LTRIM(clientintro.LawInfLawyerName)) AS ClientIntroducing
		,	LTRIM(RTRIM(ISNULL(ClientInfoSortName, ''))) AS ClientInfoSortName
	,LTRIM(RTRIM(ISNULL(ContactSortName, ''))) AS ContactSortName
	,LTRIM(RTRIM(ISNULL(PersonInfoSortName, ''))) AS PersonInfoSortName	
	, dbo.Contact.ContactID AS Identifier
FROM dbo.ClntInf RIGHT OUTER JOIN
 dbo.Person ON dbo.ClntInf.PersonID = dbo.Person.PersonInfoID RIGHT OUTER JOIN
 dbo.Contact ON dbo.Person.PersonInfoID = dbo.Contact.PersonID LEFT OUTER JOIN
 dbo.CtctType AS CtctType ON dbo.Contact.ContactMainContactType = CtctType.TypeID LEFT OUTER JOIN
 dbo.AddrInf ON dbo.Person.PersonInfoMainAddressID = dbo.AddrInf.AddressID LEFT OUTER JOIN
 dbo.LawInf AS clientintro ON clientintro.LawyerID = dbo.ClntInf.LawyerID
						 LEFT OUTER JOIN APVendLi ON APVendLi.APVendorListPersonID = dbo.Person.PersonInfoID
WHERE (dbo.Contact.ContactID IS NOT NULL)
AND APVendLi.APVendorListPersonID IS NULL
--AND dbo.Contact.ContactID=522
--and ISNULL(dbo.ClntInf.ClientInfoClientNum, '')='69'
and	dbo.Contact.ContactID not in (SELECT dbo.Contact.ContactID AS Identifier				 
								FROM dbo.ClntInf RIGHT OUTER JOIN
								 dbo.Person ON dbo.ClntInf.PersonID = dbo.Person.PersonInfoID RIGHT OUTER JOIN
								 dbo.Contact ON dbo.Person.PersonInfoID = dbo.Contact.PersonID LEFT OUTER JOIN
								 dbo.CtctType AS CtctType ON dbo.Contact.ContactMainContactType = CtctType.TypeID LEFT OUTER JOIN
								 dbo.AddrInf ON dbo.Person.PersonInfoMainAddressID = dbo.AddrInf.AddressID LEFT OUTER JOIN
								 dbo.LawInf AS clientintro ON clientintro.LawyerID = dbo.ClntInf.LawyerID
								LEFT OUTER JOIN APVendLi ON APVendLi.APVendorListPersonID = dbo.Person.PersonInfoID
								WHERE (dbo.Contact.ContactID IS NOT NULL)
								AND APVendLi.APVendorListPersonID IS NULL
								AND (isnull(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoFirst)), '')='' AND isnull(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoLastName)), '')='' AND isnull(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoCompany)), '')='' AND isnull(RTRIM(LTRIM(dbo.Contact.ContactFirmName)), '')='' AND isnull(RTRIM(LTRIM(ClientInfoSortName)), '')='' AND isnull(RTRIM(LTRIM(ContactSortName)), '')='' AND isnull(RTRIM(LTRIM(PersonInfoSortName)), '')='')
								and not exists (select * from MattInf a where a.ClientInfoClientID= dbo.ClntInf.ClientInfoClientID)
								)

GO


IF object_ID(N'[dbo].[02_Matter]') IS NOT NULL 
           DROP VIEW [dbo].[02_Matter]
GO

CREATE   VIEW [dbo].[02_Matter]
AS

SELECT TOP (100) PERCENT CASE WHEN (isnull(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoFirst)), '') = '') THEN isnull(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoLastName)), '') 
 ELSE dbo.ADDRINF.AddressInfoFirst END + ISNULL(CASE WHEN (CASE WHEN (isnull(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoFirst)), '') = '') THEN isnull(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoLastName)), '') 
 ELSE dbo.ADDRINF.AddressInfoFirst END = '') THEN ISNULL(RTRIM(LTRIM(dbo.AddrInf.AddressInfoCompany)), '') END, '') AS [Contact First Name]
 , CASE WHEN (isnull(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoFirst)), '') = '') 
 THEN '' ELSE isnull(dbo.ADDRINF.AddressInfoLastName, '') END AS [Contact Last Name]
,'' as [Display-Name]
,LTRIM(RTRIM(CASE WHEN (dbo.MATTINF.MatterInfoStatus = 0) THEN dbo.MATTINF.MatterInfoMatterNum ELSE SUBSTRING(dbo.MATTINF.MatterInfoMatterNum, 3, 15) END)) AS [Matter File #]
,CASE WHEN (dbo.MattInf.MatterInfoStatus = 0) AND (dbo.MattInf.MatterInfoCreditHold in (0,1,2,3))
THEN 'ACTIVE' ELSE 'INACTIVE' END AS Status
, ISNULL(RTRIM(LTRIM(dbo.MattInf.MatterInfoFileDesc)), '') AS [Matter Name]
, CASE WHEN (len(MatterInfoOpenDate) <> 8) THEN '' ELSE (CASE WHEN ISDATE(MatterInfoOpenDate)=1 THEN CONVERT(char(10), CONVERT(DATETIME, CONVERT(CHAR(8), MatterInfoOpenDate)), 121) ELSE '' end) END AS [Matter Open Date]
, RTRIM(LTRIM(dbo.LawInf.LawInfLawyerName)) AS [Matter Owner]
, ISNULL(dbo.TBAcctI.TBankAcctInfBank, '') AS [Trust Bank Index #]
 , ISNULL(CASE WHEN (ISNULL(dbo.MattBill.MatterBillSettingsQuotedType, 1) = 1) OR
 (dbo.MattBill.MatterBillSettingsQuotedType = 3) OR
 (dbo.MattBill.MatterBillSettingsQuotedType = 4) OR
 (dbo.MattBill.MatterBillSettingsQuotedType = 7) THEN 'Hourly' END, '') + ISNULL(CASE WHEN (dbo.MattBill.MatterBillSettingsQuotedType = 2) OR
 (dbo.MattBill.MatterBillSettingsQuotedType = 5) OR
 (dbo.MattBill.MatterBillSettingsQuotedType = 6) OR
 (dbo.MattBill.MatterBillSettingsQuotedType = 8) OR
 (dbo.MattBill.MatterBillSettingsQuotedType = 9) THEN 'FLAT' END, '') + ISNULL(CASE WHEN (dbo.MattBill.MatterBillSettingsQuotedType = 0) THEN 'Contingency' END, '') AS [Billing Method]
 ,  (CASE mattbill.MatterBillSettingsBillFrequency WHEN 73 THEN 'Include'
WHEN 77 THEN 'Monthly' WHEN 81 THEN 'Quarterly' WHEN 83 THEN 'Semi-Annually'
WHEN 65 THEN 'Annually' WHEN 88 THEN 'Exclude' WHEN 79 THEN 'Cycle1'
WHEN 84 THEN 'Cycle2' WHEN 72 THEN 'Cycle3' WHEN 70 THEN 'Cycle4'
WHEN 86 THEN 'Cycle5' WHEN 69 THEN 'Cycle6' WHEN 89 THEN 'Cycle7'
WHEN 74 THEN 'Cycle8' WHEN 66 THEN 'Cycle9' WHEN 67 THEN 'Cycle10'
WHEN 71 THEN 'Cycle11' WHEN 76 THEN 'Cycle12' END) AS [Billing Frequency]
, ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoExtraCaseNote1)), N'') 
 + N' ' + ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoExtraCaseNote2)), N'') + N' ' + ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoExtraCaseNote3)), N'') + N' ' + ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoExtraCaseNote4)), N'') 
 + N' ' + ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoExtraCaseNote5)), N'') + N' ' + ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoExtraCaseNote6)), N'') + N' ' + ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoCollectionNotes)), N'') 
 + N' ' + ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoExtraCollectNote1)), N'') + N' ' + ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoExtraCollectNote2)), N'') + N' ' + ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoExtraCollectNote3)), N'') 
 + N' ' + ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoExtraCollectNote4)), N'') + N' ' + ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoExtraCollectNote5)), N'') + N' ' + ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoExtraCollectNote6)), N'') AS Notes
 , '' AS Taxable
, RTRIM(LTRIM(dbo.AreaLaw.AreaOfLawNickName)) + '-' + RTRIM(LTRIM(dbo.AreaLaw.AreaOfLawName)) AS [Area-Of-Law]
,'' as [Ebilling Enabled]
,'' as [E-Billing-Client-Matter-Id]
,dbo.Contact.ContactID as [Contact-Key (Do not change)]
,dbo.MattInf.MatterID as [Matter-Key (Do not change)]
 ,dbo.ClntInf.ClientInfoClientNum AS Client_No, CONVERT(DECIMAL(18,2),dbo.MattInf.MatterInfoDefRateAmt) AS MatterInfoDefRateAmt, (CASE WHEN dbo.MattBal.MatterInfoLastTrust <> 0 THEN CONVERT(NVARCHAR(4), LEFT(dbo.MattBal.MatterInfoLastTrust, 4)) 
 + '-' + CONVERT(NVARCHAR(2), SUBSTRING(CONVERT(NVARCHAR(MAX), dbo.MattBal.MatterInfoLastTrust), 5, 2)) + '-' + CONVERT(NVARCHAR(2), RIGHT(dbo.MattBal.MatterInfoLastTrust, 2)) 
 ELSE CONVERT(NVARCHAR(MAX), dbo.MattBal.MatterInfoLastTrust) END) AS MatterInfoLastTrust, 
 dbo.MattInf.MatterInfoMatterNum
 , CONVERT(DECIMAL(18,2),ISNULL(MattBal.MatterInfoTrustBal, 0) + ISNULL(MattBal.MatterInfoTrustBal1, 0) + ISNULL(MattBal.MatterInfoTrustBal2, 0) + ISNULL(MattBal.MatterInfoTrustBal3, 0) 
 + ISNULL(MattBal.MatterInfoTrustBal4, 0) + ISNULL(MattBal.MatterInfoTrustBal5, 0) + ISNULL(MattBal.MatterInfoTrustBal6, 0) + ISNULL(MattBal.MatterInfoTrustBal7, 0) + ISNULL(MattBal.MatterInfoTrustBal8, 0) 
 + ISNULL(MattBal.MatterInfoTrustBal9, 0) + ISNULL(MattBal.MatterInfoTrustBal10, 0)) AS MatterInfoTrustBal, CONVERT(DECIMAL(18,2),MattBal.MatterInfoARBal) AS MatterInfoARBal, CONVERT(DECIMAL(18,2),ISNULL(MattBal.MatterInfoTotFees, 0) - ISNULL(MattBal.MatterInfoBilledFees, 0)) AS UnbilledFees, CONVERT(DECIMAL(18,2),ISNULL(MattBal.MatterInfoTotDisbs, 0) - ISNULL(MattBal.MatterInfoBilledDisbs, 0)) AS UnbilledExpenses
 , ISNULL(CONVERT(DATE,CONVERT(NVARCHAR(10),(SELECT CASE WHEN MAX(MaxDate) <> 0 THEN MAX(MaxDate) END
FROM (VALUES (CASE WHEN ISDATE(MattBal.MatterInfoLastFeeDate)=1 THEN MattBal.MatterInfoLastFeeDate ELSE '' END)
			, (CASE WHEN ISDATE(MattBal.MatterInfoLastDisbDate)=1 THEN MattBal.MatterInfoLastDisbDate ELSE '' END)
			, (CASE WHEN ISDATE(MattBal.MatterInfoLastRcptDate)=1 THEN MattBal.MatterInfoLastRcptDate ELSE '' END)
			, (CASE WHEN ISDATE(MattBal.MatterInfoLastBilled)=1 THEN MattBal.MatterInfoLastBilled ELSE '' END)
			, (CASE WHEN ISDATE(MattBal.MatterInfoLastTrust)=1 THEN MattBal.MatterInfoLastTrust ELSE '' END)
			, (CASE WHEN ISDATE(MattBal.MatterInfoLastSOADate)=1 THEN MattBal.MatterInfoLastSOADate ELSE '' END)
			) AS GetMaxDate(MaxDate)))),CASE WHEN ISDATE(MatterInfoOpenDate)=1 THEN CONVERT(char(10), CONVERT(DATETIME, CONVERT(CHAR(8), MatterInfoOpenDate)), 121) ELSE '' END) AS LastTransactionDate
, RTRIM(LTRIM(reflaw.LawInfLawyerName)) AS AssignedLawyer
, RTRIM(LTRIM(dbo.PCUser.PClawUserName)) AS AssistantAssigned
, RTRIM(LTRIM(dbo.PCUser.PClawUserDescr)) AS AssistantAssignedDescr
, RTRIM(LTRIM(clientintro.LawInfLawyerName)) AS ClientIntroducing
--, LTRIM(RTRIM(STUFF((SELECT ', ' + matintrolaw.LawInfLawyerName 
--		 FROM dbo.MattInf AS m 
--		 LEFT OUTER JOIN CaseLwyr AS mi ON mi.MatterID = m.MatterID 
--		 LEFT OUTER JOIN dbo.LawInf AS matintrolaw ON mi.LawyerID = matintrolaw.LawyerID 
--		 WHERE dbo.MattInf.MatterID = m.MatterID 
-- FOR XML PATH('')), 1, 1, ''))) AS MatterIntroducing
 , LTRIM(RTRIM(STUFF((SELECT distinct ', ' + matintrolaw.LawInfLawyerName 
		 FROM dbo.MattInf AS m 
		 LEFT OUTER JOIN CaseLwyr AS mi ON mi.MatterID = m.MatterID 
		 LEFT OUTER JOIN dbo.LawInf AS matintrolaw ON mi.LawyerID = matintrolaw.LawyerID 
		 WHERE dbo.MattInf.MatterID = m.MatterID 
		 and mi.CaseLawyerInfoType=2
 FOR XML PATH('')), 1, 1, ''))) AS MatterIntroducing
 ,(select isnull(max(CaseLawyerCasePct),0) from CaseLwyr where CaseLwyr.CaseLawyerInfoType=1 and CaseLwyr.MatterID=dbo.MattInf.MatterID) AS Percentage1,
 (select isnull(max(CaseLawyerCasePct),0) from CaseLwyr where CaseLwyr.CaseLawyerInfoType=2 and CaseLwyr.MatterID=dbo.MattInf.MatterID) AS Percentage2,
 (select isnull(max(CaseLawyerCasePct),0) from CaseLwyr where CaseLwyr.CaseLawyerInfoType=3 and CaseLwyr.MatterID=dbo.MattInf.MatterID) AS Percentage3,
  dbo.MattInf.MatterInfoDefRateType
 , dbo.ClntInf.ClientInfoSecondaryPersonID AS Additional_Client_ID, LTRIM(RTRIM(sec_contact.ContactSortName)) AS Additional_Client_Name, LTRIM(RTRIM(Majorclient.ClientInfoClientNum)) AS MajorClient_ClientNumber
 , LTRIM(RTRIM(Majorclient.ClientInfoDisplayAs)) AS MajorClient_ClientDisplayName
,  CASE MatterInfoReferredByType WHEN 1 then 'Others' WHEN 0 THEN 'Others' When 2 then 'Contact' when 3 then 'Referal Source' else 'N/A' END AS Referral_Type
 ,CASE MatterInfoReferredByType WHEN 1 THEN LTRIM(RTRIM(dbo.MattInf.MatterInfoReferredBy)) WHEN 0 THEN LTRIM(RTRIM(dbo.MattInf.MatterInfoReferredBy))
 WHEN 2 THEN (SELECT LTRIM(RTRIM(ContactSortName)) from dbo.Contact where dbo.Contact.ContactID = dbo.mattinf.MatterInfoReferredBy and dbo.MattInf.MatterInfoReferredByType ='2') 
 WHEN 3 THEN (SELECT LTRIM(RTRIM(RefSourceDescription)) from dbo.RefSource where dbo.RefSource.RefSourceID = dbo.mattinf.MatterInfoReferredBy and dbo.MattInf.MatterInfoReferredByType ='3')  
 ELSE LTRIM(RTRIM(MatterInfoReferredBy)) END AS Referral
,CASE WHEN (len(dbo.MattInf.MatterInfoDestroyDate) = 8) THEN CASE WHEN ISDATE(MatterInfoDestroyDate)=1 THEN CONVERT(char(10), CONVERT(DATETIME, CONVERT(CHAR(8), dbo.MattInf.MatterInfoDestroyDate)), 121) ELSE '' END END AS Matter_Destroy_Date
, ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoCaseNotes)), N'') AS Memo
 ,RTRIM(LTRIM(dbo.LawInf.LawInfNickName)) AS MatterOwnerNameInitials
 , RTRIM(LTRIM(dbo.AreaLaw.AreaOfLawNickName)) AS [Type of Law Initials]
 , (CASE WHEN LTRIM(RTRIM(dbo.MattInf.MatterInfoMatterNum)) LIKE '%[__]%' THEN left(dbo.MattInf.MatterInfoMatterNum, charindex('_', dbo.MattInf.MatterInfoMatterNum) - 1)
		WHEN LTRIM(RTRIM(dbo.MattInf.MatterInfoMatterNum)) LIKE '% %' THEN left(dbo.MattInf.MatterInfoMatterNum, charindex(' ', dbo.MattInf.MatterInfoMatterNum) - 1)
		ELSE LTRIM(RTRIM(dbo.MattInf.MatterInfoMatterNum)) END) AS MatterNum_Per_LOC
	  	 ,CONVERT(DECIMAL(10,2),MattBill.MatterBillSettingsInterestRate) as [InterestRate]
		 ,LTRIM(RTRIM(dbo.mattinf.MatterInfoFileLocation)) AS MatterInfoFileLocation,LTRIM(RTRIM( dbo.mattinf.MatterInfoCrossReference)) AS MatterInfoCrossReference, LTRIM(RTRIM(ClntInf.ClientInfoSortName)) AS ClientInfoSortName
		 ,MatterInfoGSTDisbs ,dbo.MattInf.MatterID, dbo.Contact.ContactID
, (CASE WHEN CHARINDEX('~', MatterInfoSpareString,0)>0 THEN LEFT(MatterInfoSpareString, CHARINDEX('~', MatterInfoSpareString) - 1) ELSE '' END) AS Bill_Memos
, (CASE WHEN CHARINDEX('~', MatterInfoSpareString,0)>0 THEN RIGHT(MatterInfoSpareString, CHARINDEX('~', REVERSE(MatterInfoSpareString)) - 2) ELSE '' END) AS Pre_Bill_Memos
, MattInf.MatterInfoGSTFees AS [GST On Fees], MattInf.MatterInfoGSTDisbs AS [GST On Disbursement], MattInf.MatterInfoSalesTaxFees AS [Sales Tax On Fees], MattInf.MatterInfoSalesTaxDisbs AS [Sales Tax On Disbursement]
FROM dbo.AddrInf RIGHT OUTER JOIN
 dbo.Person INNER JOIN
 dbo.Contact ON dbo.Person.PersonInfoID = dbo.Contact.PersonID RIGHT OUTER JOIN
 dbo.ClntInf ON dbo.Person.PersonInfoID = dbo.ClntInf.PersonID ON dbo.AddrInf.AddressID = dbo.Person.PersonInfoMainAddressID RIGHT OUTER JOIN
 dbo.TBAcctI RIGHT OUTER JOIN
 dbo.MattBill RIGHT OUTER JOIN
 dbo.AreaLaw RIGHT OUTER JOIN
 dbo.LawInf RIGHT OUTER JOIN
 dbo.MattInf ON dbo.LawInf.LawyerID = dbo.MattInf.MatterInfoRespLwyr ON dbo.AreaLaw.AreaOfLawID = dbo.MattInf.MatterInfoTypeofLaw ON 
 dbo.MattBill.MatterBillSettingsSeqID = dbo.MattInf.MatterInfoSpareLong2 LEFT OUTER JOIN
 dbo.MattBal ON dbo.MattInf.MatterID = dbo.MattBal.MatterID ON dbo.TBAcctI.TBankAcctInfBankAccountID = dbo.MattBal.MatterInfoTrustAcct1 ON 
 dbo.ClntInf.ClientInfoClientID = dbo.MattInf.ClientInfoClientID
 LEFT OUTER JOIN dbo.LawInf as reflaw on reflaw.LawyerID= dbo.MattInf.MatterInfoRefLwyr
 LEFT OUTER JOIN dbo.PCUser ON dbo.MattInf.MatterInfoSecretaryID = dbo.PCUser.PCLawUserID
 LEFT OUTER JOIN dbo.LawInf as clientintro on clientintro.LawyerID= dbo.ClntInf.LawyerID
 LEFT OUTER JOIN Person AS sec_person ON sec_person.PersonInfoID = dbo.ClntInf.ClientInfoSecondaryPersonID
LEFT OUTER JOIN dbo.Contact AS sec_contact ON sec_contact.PersonID = sec_person.PersonInfoID
LEFT OUTER JOIN ClntInf AS Majorclient ON Majorclient.ClientInfoClientID = MattInf.MatterInfoMajorClientID
 WHERE (dbo.MattInf.MatterID IS NOT NULL)
AND dbo.MattInf.MatterInfoStatus <> 2



GO


IF object_ID(N'[dbo].[03_All_Billing_Addresses]') IS NOT NULL 
           DROP VIEW [dbo].[03_All_Billing_Addresses]
GO

CREATE   VIEW [dbo].[03_All_Billing_Addresses]
AS
SELECT DISTINCT LTRIM(RTRIM(v_matter.[Matter File #])) AS MatterFileNumber, 
v_matter.MatterID, 
v_matter.Status, 
v_matter.ContactID, 
LTRIM(RTRIM(v_contact.[First Name])) AS c_FirstName, 
LTRIM(RTRIM(v_contact.[Last Name])) AS c_LastName, 
LTRIM(RTRIM(v_contact.[Company (Entity)])) AS c_Company ,
LTRIM(RTRIM(addr1.AddressInfoAttLast)) AS Attention_to, 
LTRIM(RTRIM(addr1.AddressInfoFirst)) AS Billing1_FirstName, 
LTRIM(RTRIM(addr1.AddressInfoMiddle)) AS Billing1_MiddleName, 
LTRIM(RTRIM(addr1.AddressInfoLastName)) AS Billing1_LastName,
LTRIM(RTRIM(addr1.AddressInfoCompany)) AS Billing1_Company, 
LTRIM(RTRIM(addr1.AddressInfoAddrLine1)) AS Billing1_Address1, 
LTRIM(RTRIM(addr1.AddressInfoAddrLine2)) AS Billing1_Address2, 
LTRIM(RTRIM(addr1.AddressInfoCity)) AS Billing1_City, 
LTRIM(RTRIM(addr1.AddressInfoProv)) AS Billing1_Province, 
LTRIM(RTRIM(addr1.AddressInfoCode)) AS Billing1_Postal
, LTRIM(RTRIM(addr1.AddressInfoCountry)) As Billing1_Country
, LTRIM(RTRIM(addr1.AddressInfoBusPhone)) As Billing1_WorkPhone
, LTRIM(RTRIM(addr1.AddressInfoCellPhone)) As Billing1_CellPhone
, LTRIM(RTRIM(addr1.AddressInfoHomeEmail)) As Billing1_Email
, LTRIM(RTRIM(addr1.AddressInfoInternetAddr)) As Billing1_EmailInternet
, LTRIM(RTRIM(addr1.AddressInfoHomePhone)) As Billing1_HomePhone
, LTRIM(RTRIM(addr1.AddressInfoFaxPhone)) As Billing1_FaxPhone
, LTRIM(RTRIM(addr1.AddressInfoHomeFaxPhone)) As Billing1_FaxPhoneHome, 

LTRIM(RTRIM(addr2.AddressInfoFirst)) AS Billing2_FirstName, 
LTRIM(RTRIM(addr2.AddressInfoMiddle)) AS Billing2_MiddleName, 
LTRIM(RTRIM(addr2.AddressInfoLastName)) AS Billing2_LastName, 
LTRIM(RTRIM(addr2.AddressInfoCompany)) AS Billing2_Company,
LTRIM(RTRIM(addr2.AddressInfoAddrLine1)) AS Billing2_Address1, 
LTRIM(RTRIM(addr2.AddressInfoAddrLine2)) AS Billing2_Address2,
LTRIM(RTRIM(addr2.AddressInfoCity)) AS Billing2_City, 
LTRIM(RTRIM(addr2.AddressInfoProv)) AS Billing2_Province, 
LTRIM(RTRIM(addr2.AddressInfoCode)) AS Billing2_Postal
, LTRIM(RTRIM(addr2.AddressInfoCountry)) As Billing2_Country
, LTRIM(RTRIM(addr2.AddressInfoBusPhone)) As Billing2_WorkPhone
, LTRIM(RTRIM(addr2.AddressInfoCellPhone)) As Billing2_CellPhone
, LTRIM(RTRIM(addr2.AddressInfoHomeEmail)) As Billing2_Email
, LTRIM(RTRIM(addr2.AddressInfoInternetAddr)) As Billing2_EmailInternet
, LTRIM(RTRIM(addr2.AddressInfoHomePhone)) As Billing2_HomePhone
, LTRIM(RTRIM(addr2.AddressInfoFaxPhone)) As Billing2_FaxPhone
, LTRIM(RTRIM(addr2.AddressInfoHomeFaxPhone)) As Billing2_FaxPhoneHome,

LTRIM(RTRIM(addr3.AddressInfoFirst)) AS Billing3_FirstName, 
LTRIM(RTRIM(addr3.AddressInfoMiddle)) AS Billing3_MiddleName,
LTRIM(RTRIM(addr3.AddressInfoLastName)) AS Billing3_LastName,
LTRIM(RTRIM(addr3.AddressInfoCompany)) AS Billing3_Company, 
LTRIM(RTRIM(addr3.AddressInfoAddrLine1)) AS Billing3_Address1,
LTRIM(RTRIM(addr3.AddressInfoAddrLine2)) AS Billing3_Address2, 
LTRIM(RTRIM(addr3.AddressInfoCity)) AS Billing3_City, 
LTRIM(RTRIM(addr3.AddressInfoProv)) AS Billing3_Province, 
LTRIM(RTRIM(addr3.AddressInfoCode)) AS Billing3_Postal 
, LTRIM(RTRIM(addr3.AddressInfoCountry)) As Billing3_Country
, LTRIM(RTRIM(addr3.AddressInfoBusPhone)) As Billing3_WorkPhone
, LTRIM(RTRIM(addr3.AddressInfoCellPhone)) As Billing3_CellPhone
, LTRIM(RTRIM(addr3.AddressInfoHomeEmail)) As Billing3_Email
, LTRIM(RTRIM(addr3.AddressInfoInternetAddr)) As Billing3_EmailInternet
, LTRIM(RTRIM(addr3.AddressInfoHomePhone)) As Billing3_HomePhone
, LTRIM(RTRIM(addr3.AddressInfoFaxPhone)) As Billing3_FaxPhone
, LTRIM(RTRIM(addr3.AddressInfoHomeFaxPhone)) As Billing3_FaxPhoneHome,

LTRIM(RTRIM(addr4.AddressInfoFirst)) AS Billing4_FirstName, 
LTRIM(RTRIM(addr4.AddressInfoMiddle)) AS Billing4_MiddleName,
LTRIM(RTRIM(addr4.AddressInfoLastName)) AS Billing4_LastName, 
LTRIM(RTRIM(addr4.AddressInfoCompany)) AS Billing4_Company,
LTRIM(RTRIM(addr4.AddressInfoAddrLine1)) AS Billing4_Address1,
LTRIM(RTRIM(addr4.AddressInfoAddrLine2)) AS Billing4_Address2, 
LTRIM(RTRIM(addr4.AddressInfoCity)) AS Billing4_City, 
LTRIM(RTRIM(addr4.AddressInfoProv)) AS Billing4_Province, 
LTRIM(RTRIM(addr4.AddressInfoCode)) AS Billing4_Postal
, LTRIM(RTRIM(addr4.AddressInfoCountry)) As Billing4_Country
, LTRIM(RTRIM(addr4.AddressInfoBusPhone)) As Billing4_WorkPhone
, LTRIM(RTRIM(addr4.AddressInfoCellPhone)) As Billing4_CellPhone
, LTRIM(RTRIM(addr4.AddressInfoHomeEmail)) As Billing4_Email
, LTRIM(RTRIM(addr4.AddressInfoInternetAddr)) As Billing4_EmailInternet
, LTRIM(RTRIM(addr4.AddressInfoHomePhone)) As Billing4_HomePhone
, LTRIM(RTRIM(addr4.AddressInfoFaxPhone)) As Billing4_FaxPhone
, LTRIM(RTRIM(addr4.AddressInfoHomeFaxPhone)) As Billing4_FaxPhoneHome,
	
LTRIM(RTRIM(addr5.AddressInfoFirst)) AS Billing5_FirstName, 
LTRIM(RTRIM(addr5.AddressInfoMiddle)) AS Billing5_MiddleName, 
LTRIM(RTRIM(addr5.AddressInfoLastName)) AS Billing5_LastName, 
LTRIM(RTRIM(addr5.AddressInfoCompany)) AS Billing5_Company,
LTRIM(RTRIM(addr5.AddressInfoAddrLine1)) AS Billing5_Address1, 
LTRIM(RTRIM(addr5.AddressInfoAddrLine2)) AS Billing5_Address2, 
LTRIM(RTRIM(addr5.AddressInfoCity)) AS Billing5_City,
LTRIM(RTRIM(addr5.AddressInfoProv)) AS Billing5_Province,
LTRIM(RTRIM(addr5.AddressInfoCode)) AS Billing5_Postal
, LTRIM(RTRIM(addr5.AddressInfoCountry)) As Billing5_Country
, LTRIM(RTRIM(addr5.AddressInfoBusPhone)) As Billing5_WorkPhone
, LTRIM(RTRIM(addr5.AddressInfoCellPhone)) As Billing5_CellPhone
, LTRIM(RTRIM(addr5.AddressInfoHomeEmail)) As Billing5_Email
, LTRIM(RTRIM(addr5.AddressInfoInternetAddr)) As Billing5_EmailInternet
, LTRIM(RTRIM(addr5.AddressInfoHomePhone)) As Billing5_HomePhone
, LTRIM(RTRIM(addr5.AddressInfoFaxPhone)) As Billing5_FaxPhone
, LTRIM(RTRIM(addr5.AddressInfoHomeFaxPhone)) As Billing5_FaxPhoneHome
,LTRIM(RTRIM(v_matter.[Contact First Name])) AS m_FirstName, 
LTRIM(RTRIM(v_matter.[Contact Last Name])) AS m_LastName
						 
FROM dbo.[02_Matter] AS v_matter 
INNER JOIN dbo.MattInf AS m ON v_matter.MatterID = m.MatterID 
LEFT OUTER JOIN [01_Contact] AS v_contact ON v_contact.Identifier = v_matter.ContactID 
LEFT OUTER JOIN dbo.AddrInf AS addr1 ON m.MatterInfoBillAddID = addr1.AddressID 
LEFT OUTER JOIN dbo.AddrInf AS addr2 ON m.MatterInfoBillAddID2 = addr2.AddressID 
LEFT OUTER JOIN dbo.AddrInf AS addr3 ON m.MatterInfoBillAddID3 = addr3.AddressID 
LEFT OUTER JOIN dbo.AddrInf AS addr4 ON m.MatterInfoBillAddID4 = addr4.AddressID 
LEFT OUTER JOIN dbo.AddrInf AS addr5 ON m.MatterInfoBillAddID5 = addr5.AddressID


GO


IF object_ID(N'[dbo].[04_Relationship]') IS NOT NULL 
           DROP VIEW [dbo].[04_Relationship]
GO

CREATE   VIEW [04_Relationship]
AS

WITH CTE AS(
SELECT dbo.MattInf.MatterID
, dbo.Contact.ContactID
, RTRIM(LTRIM(dbo.CtctType.CtctTypeDescription)) as CtctTypeDescription
, RTRIM(LTRIM(dbo.Contact.ContactSortName)) as ContactSortName
, RTRIM(LTRIM(dbo.MattInf.MatterInfoSortName)) as MatterInfoSortName
, RTRIM(LTRIM(dbo.MattInf.MatterInfoFileDesc)) as MatterInfoFileDesc
, RTRIM(LTRIM(dbo.MattInf.MatterInfoMatterNum))as MatterInfoMatterNum
, RTRIM(LTRIM(dbo.Contact.ContactFirmName)) as ContactFirmName

, ISNULL(RTRIM(LTRIM(dbo.MattInf.MatterInfoFileDesc)), '') AS Matter_Name
, CASE WHEN (ISNULL(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoFirst)), '') = '') THEN ISNULL(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoLastName)), '') ELSE dbo.ADDRINF.AddressInfoFirst END 
	+ ISNULL(CASE WHEN (CASE WHEN (ISNULL(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoFirst)), '') = '') THEN ISNULL(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoLastName)), '') ELSE dbo.ADDRINF.AddressInfoFirst END = '') 
	THEN ISNULL(RTRIM(LTRIM(dbo.AddrInf.AddressInfoCompany)), '') END, '') AS FirstName
, CASE WHEN (ISNULL(RTRIM(LTRIM(dbo.ADDRINF.AddressInfoFirst)), '') = '') THEN '' ELSE ISNULL(dbo.ADDRINF.AddressInfoLastName, '') END AS LastName
, ISNULL(RTRIM(LTRIM(dbo.Contact.ContactFirmName)), '') AS Company


FROM dbo.MattInf
INNER JOIN dbo.Party ON dbo.MattInf.MatterID = dbo.Party.MatterID 
LEFT OUTER JOIN dbo.CtctType ON dbo.Party.PartySpareLong = dbo.CtctType.TypeID
LEFT OUTER JOIN dbo.Contact ON dbo.Party.PartySplitMatterID = dbo.Contact.ContactID 
LEFT OUTER JOIN dbo.Person ON dbo.Person.PersonInfoID = dbo.Contact.PersonID
LEFT OUTER JOIN dbo.AddrInf ON dbo.AddrInf.AddressID = dbo.Person.PersonInfoMainAddressID
where dbo.MattInf.MatterInfoStatus <> 2
)
select 
 TBL_Final.MatterID as [Matter-Key]
, M.[Matter File #] as [Matter File #]
, (CASE WHEN ISNULL(M.[Contact Last Name], '') <> '' THEN ISNULL(M.[Contact Last Name], '') + ', ' ELSE '' END) 
	+ ISNULL(M.[Contact First Name], '') as [Client Name]
, TBL_Final.Matter_Name as [Matter Name]
, TBL_Final.ContactID as [Contact-Key]
, ContactSortName as [Contact Name (Related Party)]
, TBL_Final.CtctTypeDescription as [Relation-Type]
, '' as [Notes]

, (CASE WHEN ISNULL(TBL_Final.LastName, '') <> '' THEN ISNULL(TBL_Final.LastName, '') + ', ' ELSE '' END) 
	+ ISNULL(TBL_Final.FirstName, '') 
	+ (CASE WHEN ISNULL(TBL_Final.Company, '') <> '' THEN '-' + ISNULL(TBL_Final.Company, '') ELSE '' END) AS Display_Name	-- Newly added by Dipak
, TBL_Final.ContactSortName
, TBL_Final.MatterInfoSortName
, TBL_Final.MatterInfoFileDesc
, TBL_Final.MatterInfoMatterNum
, TBL_Final.ContactFirmName

FROM CTE as TBL_Final
INNER JOIN [02_Matter] AS M ON TBL_Final.MatterID = M.[Matter-Key (Do not change)]


GO


IF object_ID(N'[dbo].[04_1_Additional_Party_ForRelation]') IS NOT NULL 
           DROP VIEW [dbo].[04_1_Additional_Party_ForRelation]
GO

CREATE   VIEW [dbo].[04_1_Additional_Party_ForRelation]
AS
SELECT dbo.ClntInf.ClientInfoSecondaryPersonID AS Additional_Client_Number
, sec_contact.ContactID As Additional_Contact_Key
, sec_contact.ContactSortName AS Additional_Client_Name
, LTRIM(RTRIM(vContact.[Contact Type])) AS ContactType
, LTRIM(RTRIM(vContact.[First Name])) AS FirstName
, LTRIM(RTRIM(vContact.[Last Name])) AS LastName
, LTRIM(RTRIM(CASE WHEN (dbo.MATTINF.MatterInfoStatus = 0) THEN dbo.MATTINF.MatterInfoMatterNum ELSE SUBSTRING(dbo.MATTINF.MatterInfoMatterNum, 3, 15) END)) AS MatterFileNumber
, dbo.MattInf.MatterID
, vMatter.ContactID AS Client_Contact_Key
, LTRIM(RTRIM(vMatter.[Contact First Name])) AS Client_FirstName
, LTRIM(RTRIM(vMatter.[Contact Last Name])) AS Client_LastName
, vContact.[Work Phone]
, vContact.[Cell Phone]
, LTRIM(RTRIM(vContact.[Email Address])) AS EmailAddress
, LTRIM(RTRIM(vContact.Address1)) AS Address1
, LTRIM(RTRIM(vContact.Address2)) AS Address2
, LTRIM(RTRIM(vContact.City)) AS City
, LTRIM(RTRIM(vContact.State)) AS State
, vContact.Zip
, LTRIM(RTRIM(vContact.Country)) AS Country
, vContact.[Home-Phone]
, vContact.Fax

FROM dbo.ClntInf
LEFT OUTER JOIN Person AS sec_person ON sec_person.PersonInfoID = dbo.ClntInf.ClientInfoSecondaryPersonID 
LEFT OUTER JOIN dbo.Contact AS sec_contact ON sec_contact.PersonID = sec_person.PersonInfoID
LEFT OUTER JOIN dbo.MattInf ON dbo.ClntInf.ClientInfoClientID = dbo.MattInf.ClientInfoClientID 
LEFT OUTER JOIN [01_Contact] AS vContact ON vContact.Identifier = sec_contact.ContactID
LEFT OUTER JOIN [02_Matter] AS vMatter ON vMatter.MatterID = dbo.MattInf.MatterID

WHERE dbo.ClntInf.ClientInfoSecondaryPersonID>0
AND dbo.MattInf.MatterInfoStatus <> 2

GO


IF object_ID(N'[dbo].[05_Notes]') IS NOT NULL 
           DROP VIEW [dbo].[05_Notes]
GO

CREATE   VIEW [dbo].[05_Notes]
AS 
SELECT MatterID as [Matter-Key]
, LTRIM(RTRIM(CASE WHEN (dbo.MATTINF.MatterInfoStatus = 0) THEN dbo.MATTINF.MatterInfoMatterNum ELSE SUBSTRING(dbo.MATTINF.MatterInfoMatterNum, 3, 15) END)) AS [Matter File #]
-- CASE WHEN (len(MatterInfoOpenDate) <> 8) THEN '' ELSE CONVERT(char(10), CONVERT(DATETIME, CONVERT(CHAR(8), MatterInfoOpenDate)), 121) END AS [Note Date]
 ,'' as [Client Name], 
 ISNULL(LTRIM(RTRIM(MatterInfoFileDesc)), '') AS [Matter Name]
, CASE WHEN (len(MatterInfoOpenDate) <> 8) THEN '' ELSE CASE WHEN ISDATE(MatterInfoOpenDate)=1 THEN CONVERT(char(10), CONVERT(DATETIME, CONVERT(CHAR(8), MatterInfoOpenDate)), 121) ELSE '' END END AS [Date-Time]
,'' as [User-Name] , 'Matter Manager Notes' AS [Subject]
  , ISNULL(LTRIM(RTRIM(MatterInfoCaseNotes)), N'') + ISNULL(LTRIM(RTRIM(MatterInfoExtraCaseNote1)), N'') + N' ' + ISNULL(LTRIM(RTRIM(MatterInfoExtraCaseNote2)), N'') 
 + N' ' + ISNULL(LTRIM(RTRIM(MatterInfoExtraCaseNote3)), N'') + N' ' + ISNULL(LTRIM(RTRIM(MatterInfoExtraCaseNote4)), N'') + N' ' + ISNULL(LTRIM(RTRIM(MatterInfoExtraCaseNote5)), N'') + N' ' + ISNULL(LTRIM(RTRIM(MatterInfoExtraCaseNote6)), N'') 
 + N' ' + ISNULL(LTRIM(RTRIM(MatterInfoCollectionNotes)), N'') + N' ' + ISNULL(LTRIM(RTRIM(MatterInfoExtraCollectNote1)), N'') + N' ' + ISNULL(LTRIM(RTRIM(MatterInfoExtraCollectNote2)), N'') + N' ' + ISNULL(LTRIM(RTRIM(MatterInfoExtraCollectNote3)), N'') 
 + N' ' + ISNULL(LTRIM(RTRIM(MatterInfoExtraCollectNote4)), N'') + N' ' + ISNULL(LTRIM(RTRIM(MatterInfoExtraCollectNote5)), N'') + N' ' + ISNULL(LTRIM(RTRIM(MatterInfoExtraCollectNote6)), N'') AS [Note]
FROM dbo.MattInf
WHERE (ISNULL(LTRIM(RTRIM(MatterInfoCaseNotes)), N'') + ISNULL(LTRIM(RTRIM(MatterInfoExtraCaseNote1)), N'') + N' ' + ISNULL(LTRIM(RTRIM(MatterInfoExtraCaseNote2)), N'') + N' ' + ISNULL(LTRIM(RTRIM(MatterInfoExtraCaseNote3)), N'') 
 + N' ' + ISNULL(LTRIM(RTRIM(MatterInfoExtraCaseNote4)), N'') + N' ' + ISNULL(LTRIM(RTRIM(MatterInfoExtraCaseNote5)), N'') + N' ' + ISNULL(LTRIM(RTRIM(MatterInfoExtraCaseNote6)), N'') + N' ' + ISNULL(LTRIM(RTRIM(MatterInfoCollectionNotes)), N'') 
 + N' ' + ISNULL(LTRIM(RTRIM(MatterInfoExtraCollectNote1)), N'') + N' ' + ISNULL(LTRIM(RTRIM(MatterInfoExtraCollectNote2)), N'') + N' ' + ISNULL(LTRIM(RTRIM(MatterInfoExtraCollectNote3)), N'') + N' ' + ISNULL(LTRIM(RTRIM(MatterInfoExtraCollectNote4)), N'') 
 + N' ' + ISNULL(LTRIM(RTRIM(MatterInfoExtraCollectNote5)), N'') + N' ' + ISNULL(LTRIM(RTRIM(MatterInfoExtraCollectNote6)), N'') > '')
 AND dbo.MattInf.MatterInfoStatus <> 2

GO


IF object_ID(N'[dbo].[05_1_NotesRelated]') IS NOT NULL 
           DROP VIEW [dbo].[05_1_NotesRelated]
GO

CREATE   VIEW [dbo].[05_1_NotesRelated]
AS
SELECT TOP (100) PERCENT 
dbo.MattInf.MatterID as [Matter-Key]
, LTRIM(RTRIM(CASE WHEN (dbo.MATTINF.MatterInfoStatus = 0) THEN dbo.MATTINF.MatterInfoMatterNum ELSE SUBSTRING(dbo.MATTINF.MatterInfoMatterNum, 3, 15) 
 END)) AS [Matter File #]
 ,'' as [Client Name]
 , ISNULL(LTRIM(RTRIM(MatterInfoFileDesc)), '') AS [Matter Name]
 , CASE WHEN (dbo.Diary.DiaryDueDate < 10) THEN '' ELSE CASE WHEN ISDATE(dbo.Diary.DiaryDueDate)=1 THEN CONVERT(char(10), CONVERT(DATETIME,CONVERT(CHAR(8), dbo.Diary.DiaryDueDate)), 121) ELSE '' END END AS [Date-Time]
 , LTRIM(RTRIM(dbo.LawInf.LawInfLawyerName)) AS [User-Name]
 , LTRIM(RTRIM(CASE WHEN (isnull(REPLACE(dbo.Diary.DiaryUserField2, '~|', ' '), '') = '') 
 THEN 'Imported Note' ELSE REPLACE(dbo.Diary.DiaryUserField2, '~|', ' ') END)) AS [Subject]
 ,'' as [Note]
 , LTRIM(RTRIM(dbo.LawInf.LawInfInitials)) AS LawInfInitials, dbo.Diary.DiaryEntryID
 --CASE WHEN (dbo.Diary.DiaryDueDate < 10) THEN '' ELSE CONVERT(char(10), CONVERT(DATETIME,CONVERT(CHAR(8), dbo.Diary.DiaryDueDate)), 121) END AS [Date Entered]
  , LTRIM(RTRIM(dbo.Diary.DiaryExplanation)) AS DiaryExplanation,
-- CASE WHEN (DiaryCompletionDate < 10) THEN '' ELSE CONVERT(char(10),CONVERT(DATETIME, CONVERT(CHAR(8), dbo.Diary.DiaryCompletionDate)), 121) END AS [Date Completed]
 CASE WHEN (DiaryCompletionDate < 10) THEN '' ELSE CASE WHEN ISDATE(dbo.Diary.DiaryCompletionDate)=1 THEN CONVERT(char(10),CONVERT(DATETIME, CONVERT(CHAR(8), dbo.Diary.DiaryCompletionDate)), 121) ELSE '' END END AS [Date Completed]
 , dbo.Diary.DiaryType
FROM dbo.Diary INNER JOIN
 dbo.MattInf ON dbo.Diary.MatterID = dbo.MattInf.MatterID LEFT OUTER JOIN
 dbo.LawInf ON dbo.Diary.DiaryUserID = dbo.LawInf.LawyerID LEFT OUTER JOIN
 dbo.Contact ON dbo.Diary.ContactID = dbo.Contact.ContactID
WHERE (dbo.Diary.DiaryEntryStatus = 0) 
AND (dbo.Diary.DiaryType = 6)
AND (dbo.Diary.DiaryExplanation IS NOT NULL)
--AND dbo.Diary.DiaryEntryID NOT IN (SELECT TimeEntryNotesID FROM dbo.TimeEnt)
AND dbo.MattInf.MatterInfoStatus <> 2 --PurgedMatters removedd


GO


IF object_ID(N'[dbo].[05_Notes_PhoneCalls_And_Messages]') IS NOT NULL 
           DROP VIEW [dbo].[05_Notes_PhoneCalls_And_Messages]
GO

CREATE     VIEW [dbo].[05_Notes_PhoneCalls_And_Messages]  
AS  
WITH CTE_TakenFor AS
(
SELECT DISTINCT IM.LinkedDocument1ID, STRING_AGG(ISNULL(IM.SendToID,''),';') AS TakenForIDs
, STRING_AGG(ISNULL(PU.PClawUserName,''),';') AS TakenForNames
FROM InstMsg AS IM
JOIN Pcuser AS PU ON IM.SendToID = PU.PClawUserID
WHERE 0=0
AND IM.LinkedDocument1ID<>0

GROUP BY IM.LinkedDocument1ID
)
  
SELECT M.MatterID as [Matter-Key]  
, M.[Matter File #]  
, M.ClientInfoSortName as [Client Name]  
, M.[Matter Name] as [Matter Name]  
, CONCAT(CONVERT(date, CAST(D.DiaryDueDate AS VARCHAR(8)), 112), ' ', RIGHT('0' + CAST((D.DiaryStartTime / 100) % 12 + CASE WHEN (D.DiaryStartTime / 100) % 12 = 0 THEN 12 ELSE 0 END AS VARCHAR), 2) + ':' + RIGHT('0' + CAST(D.DiaryStartTime % 100 AS VARCHAR), 2)  
    + ' ' + (CASE WHEN D.DiaryStartTime >= 1200 THEN 'PM' ELSE 'AM' END)) AS [Date-Time]  
, '' AS [User-Name]  
, (CASE WHEN D.DiaryType=2 THEN 'Phone Call' WHEN D.DiaryType=9 THEN 'Phone Message' END) AS [Subject]  
, D.DiaryExplanation AS Note 
,D.DiaryEntryID
,D.DiaryUserID
,'' LawInfLawyerName
,D.DiaryUserField2
,REPLACE(
        REPLACE(
            LTRIM(RTRIM(
                REPLACE(D.DiaryUserField2, '~|', ',')
            )),
        ',,,' , ','),
    ',,,' , ',') AS DiaryUserField2_Clean
, TF.TakenForIDs
, TF.TakenForNames

FROM Diary AS D  
LEFT JOIN [02_Matter] AS M ON D.MatterID = M.[Matter-Key (Do not change)]   
LEFT JOIN CTE_TakenFor AS TF ON TF.LinkedDocument1ID = D.DiaryEntryID
  
WHERE 0=0  
AND (D.DiaryEntryStatus =0)   
AND (D.DiaryType in (2,9))  


GO


IF object_ID(N'[dbo].[06_Calendar]') IS NOT NULL 
           DROP VIEW [dbo].[06_Calendar]
GO

CREATE   VIEW [dbo].[06_Calendar]
AS
SELECT DISTINCT 
dbo.[Zzzz_vMatter].MatterID AS [Matter-Key]
, LTRIM(RTRIM(dbo.[Zzzz_vMatter].MatterInfoMatterNum)) AS [Matter File #]
, LTRIM(RTRIM(dbo.[Zzzz_vMatter].ClientInfoSortName)) AS [Client Name]
, LTRIM(RTRIM(dbo.[Zzzz_vMatter].MatterInfoFileDesc)) AS [Matter Name]
, LTRIM(RTRIM(dbo.DryCode.DiaryCodesName)) AS [Event-Name]
, LTRIM(RTRIM(dbo.Diary.DiaryExplanation)) AS [Description]
, CONCAT(CASE WHEN (DiaryDueDate < 10) THEN '' ELSE CASE WHEN ISDATE(dbo.Diary.DiaryDueDate)=1 THEN CONVERT(char(10), CONVERT(DATETIME, CONVERT(CHAR(8), dbo.Diary.DiaryDueDate)), 121) ELSE '' END END,' ',CASE
 WHEN dbo.Diary.DiaryStartTime = 9000 OR dbo.Diary.DiaryStartTime = 900 THEN '09:00 AM'
 WHEN LEN(dbo.Diary.DiaryStartTime) > 3 THEN FORMAT(CAST(LEFT(CAST(dbo.Diary.DiaryStartTime AS varchar), 2) + ':' + SUBSTRING(CAST(dbo.Diary.DiaryStartTime AS varchar), 3, 2) AS DATETIME), 'hh:mm tt')
 WHEN LEN(dbo.Diary.DiaryStartTime) = 3 THEN FORMAT(CAST(LEFT(CAST(dbo.Diary.DiaryStartTime AS varchar), 1) + ':' + SUBSTRING(CAST(dbo.Diary.DiaryStartTime AS varchar), 2, 2) AS DATETIME), 'hh:mm tt')
 ELSE CAST(dbo.Diary.DiaryStartTime AS varchar)
 END) as [From-DateTime]
, CONCAT(CASE WHEN (DiaryDueDate < 10) THEN '' ELSE CASE WHEN ISDATE(dbo.Diary.DiaryDueDate)=1 THEN CONVERT(char(10), CONVERT(DATETIME, CONVERT(CHAR(8), dbo.Diary.DiaryDueDate)), 121) ELSE '' END END,' ',FORMAT(CAST(DATEADD(mi, (CAST(dbo.Diary.Duration / 3600.0 AS decimal(5, 1))*60), CASE
 WHEN dbo.Diary.DiaryStartTime = 9000 OR dbo.Diary.DiaryStartTime = 900 THEN '09:00'
 WHEN LEN(dbo.Diary.DiaryStartTime) > 3 THEN CONVERT(varchar(15), CAST(LEFT(CAST(dbo.Diary.DiaryStartTime AS varchar), 2) + ':' + SUBSTRING(CAST(dbo.Diary.DiaryStartTime AS varchar), 3, 2) AS time), 100)
 WHEN LEN(dbo.Diary.DiaryStartTime) = 3 THEN CONVERT(varchar(15), CAST(LEFT(CAST(dbo.Diary.DiaryStartTime AS varchar), 1) + ':' + SUBSTRING(CAST(dbo.Diary.DiaryStartTime AS varchar), 2, 2) AS time), 100)
 END) AS DATETIME), 'hh:mm tt')) as [To-DateTime]
, '' AS [All-Day]
, '' AS [Private]
, '' AS [Billable]
, LTRIM(RTRIM(dbo.LocCode.LocationCodesName)) AS [Location]
, LTRIM(RTRIM(dbo.LawInf.LawInfLawyerName)) AS [Owner-User-Name]
, '' AS [Created-By-User-Name]
, '' AS [Invitee-List]
, dbo.Diary.DiaryEntryID AS [Event-Key]

,CASE WHEN (DiaryDueDate < 10) THEN '' ELSE CASE WHEN ISDATE(dbo.Diary.DiaryDueDate)=1 THEN CONVERT(char(10), CONVERT(DATETIME, CONVERT(CHAR(8), dbo.Diary.DiaryDueDate)), 121) ELSE '' END END AS [Diary Due Date]
 , LTRIM(RTRIM(dbo.Diary.DiaryType)) AS DiaryType
 , dbo.Diary.DiaryReminderDate, dbo.Diary.DiaryCompletionStatus
 , LTRIM(RTRIM(dbo.DryCode.DiaryCodesNickname)) AS DiaryCodesNickname
 ,  LTRIM(RTRIM(dbo.LocCode.LocationCodesNickname)) AS LocationCodesNickname
 , CASE WHEN (DiaryDateEntered < 10) THEN '' ELSE CASE WHEN ISDATE(dbo.Diary.DiaryDateEntered)=1 THEN CONVERT(char(10), CONVERT(DATETIME, CONVERT(CHAR(8),dbo.Diary.DiaryDateEntered)), 121) ELSE '' END END AS [Date Entered]
 ,CASE WHEN (DiaryCompletionDate < 10) THEN '' ELSE CASE WHEN ISDATE(dbo.Diary.DiaryCompletionDate)=1 THEN CONVERT(char(10), CONVERT(DATETIME, CONVERT(CHAR(8), dbo.Diary.DiaryCompletionDate)), 121) ELSE '' END END AS [Date Completed]
 ,dbo.Diary.DiaryMinutesToRemind , LTRIM(RTRIM(dbo.LawInf.LawInfNickName)) AS LawInfNickName
 , LTRIM(RTRIM(dbo.LawInf.LawInfInitials)) AS LawInfInitials 
 , CAST(dbo.Diary.Duration / 3600.0 AS DECIMAL(18, 3))  AS Duration
 , LTRIM(RTRIM(dbo.[Zzzz_vMatter].ClientInfoClientNum)) AS ClientInfoClientNum
  , LTRIM(RTRIM(dbo.[Zzzz_vMatter].AddressInfoLastName)) AS AddressInfoLastName, 
 LTRIM(RTRIM(dbo.[Zzzz_vMatter].AddressInfoTitle)) AS AddressInfoTitle
 , LTRIM(RTRIM(dbo.[Zzzz_vMatter].AddressInfoFirst)) AS AddressInfoFirst
 , LTRIM(RTRIM(dbo.[Zzzz_vMatter].AddressInfoMiddle)) AS AddressInfoMiddle
 , LTRIM(RTRIM(dbo.[Zzzz_vMatter].AddressInfoSuffix)) as AddressInfoSuffix
 , LTRIM(RTRIM(dbo.[Zzzz_vMatter].AddressInfoAttLast)) as AddressInfoAttLast
 , LTRIM(RTRIM(dbo.[Zzzz_vMatter].AddressInfoAddrLine1)) as AddressInfoAddrLine1, 
 LTRIM(RTRIM(dbo.[Zzzz_vMatter].AddressInfoAddrLine2)) AS AddressInfoAddrLine2
 , LTRIM(RTRIM(dbo.[Zzzz_vMatter].AddressInfoCompany)) AS AddressInfoCompany
 , LTRIM(RTRIM(dbo.[Zzzz_vMatter].AddressInfoCity)) as AddressInfoCity
 , LTRIM(RTRIM(dbo.[Zzzz_vMatter].AddressInfoProv)) as AddressInfoProv
 , LTRIM(RTRIM(dbo.[Zzzz_vMatter].AddressInfoCode)) as AddressInfoCode
 , LTRIM(RTRIM(dbo.[Zzzz_vMatter].AddressInfoBusPhone)) as AddressInfoBusPhone
 , dbo.Diary.DiaryEntryID
FROM dbo.LocCode RIGHT OUTER JOIN
 dbo.DryCode RIGHT OUTER JOIN
 dbo.Diary LEFT OUTER JOIN
 dbo.[Zzzz_vMatter] ON dbo.Diary.MatterID = dbo.[Zzzz_vMatter].MatterID LEFT OUTER JOIN
 dbo.ILLink ON dbo.Diary.DiaryEntryID = dbo.ILLink.ItemID LEFT OUTER JOIN
 dbo.LawInf ON dbo.ILLink.LawyerID = dbo.LawInf.LawyerID ON dbo.DryCode.DiaryCodesID = dbo.Diary.DiaryCodeID ON dbo.LocCode.LocationCodesID = dbo.Diary.LocationCodeID
WHERE (dbo.Diary.DiaryEntryStatus = 0) AND (dbo.Diary.DiaryType = 0) AND (dbo.Diary.DiaryStartTime <> 0)
--(dbo.Diary.DiaryEntryStatus <> 2) AND (dbo.Diary.DiaryType = 0) AND (dbo.Diary.DiaryStartTime <> 0) --- Suggested By Susan for #2007 and need confirmation from her to do this
--WHERE (dbo.Diary.DiaryEntryStatus = 0) AND (dbo.Diary.DiaryType = 0) AND (dbo.Diary.DiaryStartTime <> 0)

GO


IF object_ID(N'[dbo].[0001_tabs_Client]') IS NOT NULL 
           DROP VIEW [dbo].[0001_tabs_Client]
GO
-- 0001_tabs_Client
CREATE   VIEW dbo.[0001_tabs_Client] AS
SELECT * FROM dbo.vw_Adapter_Client;

GO


IF object_ID(N'[dbo].[07_Tasks]') IS NOT NULL 
           DROP VIEW [dbo].[07_Tasks]
GO

CREATE   VIEW [dbo].[07_Tasks]
AS
SELECT 
TOP (100) PERCENT 
dbo.[Zzzz_vMatter].MatterID as [Matter-Key]
,'' as [Matter File #]
,'' as [Client Name]
,'' as [Matter Name]
,CASE WHEN (isnull(DiaryCodesName, '') = '') THEN '' ELSE LTRIM(RTRIM(DiaryCodesName)) END AS [Task-Name]
, LTRIM(RTRIM(dbo.Diary.DiaryExplanation)) as [Description]
,CASE WHEN (dbo.Diary.DiaryDueDate <> 0) THEN CASE WHEN ISDATE(dbo.Diary.DiaryDueDate)=1 THEN CONVERT(char(10), CONVERT(DATETIME, CONVERT(CHAR(8), dbo.Diary.DiaryDueDate)), 121) ELSE '' END ELSE CASE WHEN (dbo.Diary.DiaryReminderDate <> 0) THEN CASE WHEN ISDATE(dbo.Diary.DiaryReminderDate)=1 THEN CONVERT(char(10), CONVERT(DATETIME, CONVERT(CHAR(8), dbo.Diary.DiaryReminderDate)), 121) ELSE '' END END END AS [Start-Date]
,CASE WHEN (dbo.Diary.DiaryDueDate <> 0) THEN CASE WHEN ISDATE(dbo.Diary.DiaryDueDate)=1 THEN CONVERT(char(10), CONVERT(DATETIME, CONVERT(CHAR(8), dbo.Diary.DiaryDueDate)), 121) ELSE '' END ELSE CASE WHEN (dbo.Diary.DiaryReminderDate <> 0) THEN CASE WHEN ISDATE(dbo.Diary.DiaryReminderDate)=1 THEN CONVERT(char(10), CONVERT(DATETIME, CONVERT(CHAR(8), dbo.Diary.DiaryReminderDate)), 121) ELSE '' END END END AS [Due-Date]
, '' AS Priority, '' AS Private, '' AS Billable
, LTRIM(RTRIM(dbo.LawInf.LawInfLawyerName)) as [Owner-User-Name]
, '' as [Assigned-To-User-Name]
, CASE WHEN (dbo.Diary.DiaryCompletionStatus =0) THEN 'Incomplete' ELSE CASE WHEN (dbo.Diary.DiaryCompletionStatus =1) THEN 'Completed' END END as [Task-Status]
, dbo.Diary.DiaryEntryID as [Task-Key]

, LTRIM(RTRIM(dbo.Diary.DiaryType)) as DiaryType
, '' AS [Created By], '' AS [Invitee-List]
FROM dbo.LocCode RIGHT OUTER JOIN
 dbo.DryCode RIGHT OUTER JOIN
 dbo.Diary LEFT OUTER JOIN
 dbo.[Zzzz_vMatter] ON dbo.Diary.MatterID = dbo.[Zzzz_vMatter].MatterID LEFT OUTER JOIN
 dbo.ILLink ON dbo.Diary.DiaryEntryID = dbo.ILLink.ItemID LEFT OUTER JOIN
 dbo.LawInf ON dbo.ILLink.LawyerID = dbo.LawInf.LawyerID ON dbo.DryCode.DiaryCodesID = dbo.Diary.DiaryCodeID ON dbo.LocCode.LocationCodesID = dbo.Diary.LocationCodeID
WHERE (dbo.Diary.DiaryEntryStatus =0) AND (dbo.[Zzzz_vMatter].MatterID IS NOT NULL) 
AND (dbo.Diary.DiaryType in (0,1)) AND (dbo.LawInf.LawInfLawyerName IS NOT NULL) 
AND (dbo.Diary.DiaryStartTime = 0)


GO


IF object_ID(N'[dbo].[0002_tabs_User]') IS NOT NULL 
           DROP VIEW [dbo].[0002_tabs_User]
GO

-- 0002_tabs_User
CREATE   VIEW dbo.[0002_tabs_User] AS
SELECT * FROM dbo.vw_Adapter_User;

GO


IF object_ID(N'[dbo].[08_Vendors]') IS NOT NULL 
           DROP VIEW [dbo].[08_Vendors]
GO

CREATE   VIEW [dbo].[08_Vendors]
AS
SELECT CASE WHEN (isnull(AddressInfoFirst, '') = '') THEN LTRIM(RTRIM(AddressInfoCompany)) ELSE isnull(LTRIM(RTRIM(AddressInfoFirst)), '') END AS [First-Name]
, ISNULL(LTRIM(RTRIM(dbo.AddrInf.AddressInfoLastName)), N'') AS [Last-Name]
, '' as [Print-As]
, ISNULL(dbo.AddrInf.AddressInfoBusPhone, N'') AS [Phone]
, ISNULL(LTRIM(RTRIM(dbo.AddrInf.AddressInfoHomeEmail)), N'') AS EmailAddress
, ISNULL(LTRIM(RTRIM(dbo.AddrInf.AddressInfoAddrLine1)), N'') AS Address1
, ISNULL(LTRIM(RTRIM(dbo.AddrInf.AddressInfoAddrLine2)), N'') AS Address2
, ISNULL(LTRIM(RTRIM(dbo.AddrInf.AddressInfoCity)), N'') AS City
, ISNULL(LTRIM(RTRIM(dbo.AddrInf.AddressInfoProv)), N'') AS State
,ISNULL(LTRIM(RTRIM(dbo.AddrInf.AddressInfoCode)), N'')  AS Zip
, ISNULL(LTRIM(RTRIM(AddressInfoCountry)), N'') AS Country
, ISNULL(LTRIM(RTRIM(dbo.APVendLi.APVendorListNotes)), N'') AS Notes
, CASE WHEN (APVendorListType1099 = '(none)') OR
 (isnull(APVendorListType1099, '') <= '') THEN 'False' ELSE 'True' END AS [1099-Eligible]
,ISNULL(LTRIM(RTRIM(dbo.APVendLi.APVendorListID1099)), N'') AS TIN

, ISNULL(LTRIM(RTRIM(dbo.AddrInf.AddressInfoCompany)), N'') AS Company 
, dbo.APVendLi.APVendorListPersonID, dbo.Contact.ContactID
FROM dbo.APVendLi LEFT OUTER JOIN
 dbo.Person ON dbo.APVendLi.APVendorListPersonID = dbo.Person.PersonInfoID LEFT OUTER JOIN
 dbo.AddrInf ON dbo.Person.PersonInfoMainAddressID = dbo.AddrInf.AddressID
LEFT OUTER JOIN dbo.Contact ON dbo.Person.PersonInfoID = dbo.Contact.PersonID
WHERE dbo.APVendLi.APVendorListStatus<>1

GO


IF object_ID(N'[dbo].[0003_tabs_Category]') IS NOT NULL 
           DROP VIEW [dbo].[0003_tabs_Category]
GO

-- 0003_tabs_Category
CREATE   VIEW dbo.[0003_tabs_Category] AS
SELECT * FROM dbo.vw_Adapter_Category;

GO


IF object_ID(N'[dbo].[40_FDRC_All_InvoiceBreakdown-2004-2010]') IS NOT NULL 
           DROP VIEW [dbo].[40_FDRC_All_InvoiceBreakdown-2004-2010]
GO
CREATE     VIEW [dbo].[40_FDRC_All_InvoiceBreakdown-2004-2010]
AS  
WITH CTE_SingleLine_Item_Count AS  
    (  
    SELECT 'T' AS EntryType, TimeEnt.TimeEntryInvID AS InvoiceID, COUNT(TimeEnt.EntryID) AS Total_Records, SUM(CASE WHEN TranIDX.TranIndexEntryType IN (301,400,302,401) THEN 1 ELSE 0 END) AS Tax_Records  
    FROM TimeEnt  
    INNER JOIN TranIDX ON dbo.TimeEnt.EntryID = TranIDX.TranIndexSequenceID  
    WHERE 0=0  
    AND dbo.TranIDX.TranIndexStatus = 0  
    AND TimeEnt.TimeEntryInvID<>0  
    AND TranIDX.TranIndexEntryType IN (1,2,3,200,300,301,400,302,401,998,999,801,803)  
    --AND TimeEnt.EntryID NOT IN (SELECT EntryID FROM CTE_Tax_WO_Invs_4SLI)  
    GROUP BY TimeEnt.TimeEntryInvID  
  
    UNION ALL  
  
    SELECT 'E' AS EntryType, GBAlloc.GBankAllocInfInvID AS InvoiceID, COUNT(GBAlloc.GBankAllocInfAllocID) AS Total_Records, SUM(CASE WHEN GBankAllocInfEntryType IN (1700,1701,1803,1801,1802) THEN 1 ELSE 0 END) AS Tax_Records  
    FROM GBAlloc  
    WHERE 0=0  
    AND GBankAllocInfStatus=0  
    AND GBankAllocInfInvNumber<>0  
    AND GBankAllocInfEntryType IN (1400,1600,1650,6500,2000,2001,2002,1700,1701,1898,1899,1803,1801,1802)  
    GROUP BY GBAlloc.GBankAllocInfInvID  
    )  
, CTE_SingleLine_Item_Invoices AS  
    (  
        SELECT *   
        FROM CTE_SingleLine_Item_Count  
        WHERE Total_Records=Tax_Records  
    )  
, CTE_AfterCutoff_WO_Entries AS
    (
        SELECT DISTINCT TimeEnt.EntryID --, 'T' AS EntryType
        FROM TimeEnt  
        INNER JOIN TranIDX ON dbo.TimeEnt.EntryID = TranIDX.TranIndexSequenceID  
        INNER JOIN MattInf ON TimeEnt.MatterID = MattInf.MatterID  
        INNER JOIN ARInv ON TimeEnt.TimeEntryInvID = ARInv.InvoiceID  
  
        WHERE 0=0  
        AND dbo.TranIDX.TranIndexStatus = 0  
        AND TimeEnt.TimeEntryInvID<>0 
        AND TranIDX.TranIndexEntryType IN (801,803,998,999)
        AND TimeEnt.TimeEntryDate>CONCAT(YEAR(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1)), RIGHT(CONCAT('00',MONTH(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1))),2), RIGHT(CONCAT('00',DAY(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1))),2))
    )
  
SELECT TimeEnt.MatterID AS [Matter-Key]
, LTRIM(RTRIM(MattInf.MatterInfoMatterNum)) AS [Matter File#]  
, ISNULL(ARInv.ARInvoiceDate,TimeEnt.TimeEntryInvDate) AS [Invoice Date]  
, LTRIM(RTRIM(TimeEnt.TimeEntryInvNumber)) AS [Invoice#]  
, TimeEnt.TimeEntryInvID AS [Invoice Identifier]  
, '' AS [Client Name]  
, '' AS [Matter Name]  
, '' AS [Matter Status]  
, LTRIM(RTRIM(LawInf.LawInfLawyerName)) AS [Time Keeper]  
, (CASE WHEN TranIDX.TranIndexEntryType IN (1,2,3,200,300) OR ISNULL(SLI_Invs.InvoiceID,0)>0 THEN 'Time'   
    WHEN TranIDX.TranIndexEntryType IN (301,400) THEN 'Time GST'  
    WHEN TranIDX.TranIndexEntryType IN (302,401) THEN 'Time STax'  
    WHEN TranIDX.TranIndexEntryType IN (998,999) THEN 'Time Writeoff'  
    WHEN TranIDX.TranIndexEntryType=803 THEN 'Time GST Writeoff'  
    WHEN TranIDX.TranIndexEntryType=801 THEN 'Time STax Writeoff'  
END) AS [Entry Type]  
, TimeEnt.EntryID AS [Transaction Identifier]  
, '' AS [Rate-Type]  
, TimeEnt.TimeEntryDate AS [Entry Date]  
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesNickname)), N'') AS [ActivityCode]  
, ISNULL(LTRIM(RTRIM(dbo.TaskList.TaskListNickName)), N'') AS [Task Code/Expense Code]  
, '' AS [Task Name/Expense Name]  
, LTRIM(RTRIM(CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(TimeEnt.TimeEntryExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),TimeEnt.TimeEntryExplanation)) ELSE ISNULL(TimeEnt.TimeEntryExplanation, ActCode.ActivityCodesName) END)) AS [Description]  
, '' AS [Notes]  
, CONVERT(DECIMAL(18, 2),CASE WHEN --(TaskList.TaskListCategory = 1) AND --commented to get the Hours/Quantity values
            (LEN(TimeEnt.TimeEntryActualHours) <> 10) THEN CAST(TimeEnt.TimeEntryActualHours / 3600.0 AS decimal(18, 6)) ELSE 0 END) AS [Hours/Quantity]  
, CONVERT(DECIMAL(18, 2),TimeEnt.TimeEntryActualRate) AS [Rate/Price]  
, '' AS [Billing-Type]  
, (CASE WHEN TranIDX.TranIndexEntryType IN (1,2,3,200,300,998,999) OR ISNULL(SLI_Invs.InvoiceID,0)>0 THEN CONVERT(DECIMAL(18,2),TimeEnt.TimeEntryAmount) ELSE 0 END) AS [Fees Owed]
, 0 AS [Cost Owed]
, 0 AS [Finance Charge]
, (CASE WHEN TranIDX.TranIndexEntryType IN (301,400,803) THEN CONVERT(DECIMAL(18,2),TimeEnt.TimeEntryAmount) ELSE 0 END) AS [Fee Tax1]
, 0 AS [Cost Tax1]
, (CASE WHEN TranIDX.TranIndexEntryType IN (302,401,801) THEN CONVERT(DECIMAL(18,2),TimeEnt.TimeEntryAmount) ELSE 0 END) AS [Fee Tax2]
, 0 AS [Cost Tax2]
, CONVERT(DECIMAL(18,2),TimeEnt.TimeEntryAmount) AS [AR Balance]  
, '' AS [Comment for Analyst]  
, '' AS [Hard/Soft]  
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesName)), N'') AS [ActivityCodesName]  
, ISNULL(LTRIM(RTRIM(dbo.TaskList.TaskListName)), N'') AS [TaskListName]  
, CONVERT(NVARCHAR(500),'') AS [Type_Of_TransactionLevy]  
, ARInv.ARInvoiceInvNumber AS [Original Invoice#]
, IBA.Batch_Number  
  
FROM TimeEnt  
INNER JOIN TranIDX ON dbo.TimeEnt.EntryID = TranIDX.TranIndexSequenceID  
INNER JOIN MattInf ON TimeEnt.MatterID = MattInf.MatterID  
INNER JOIN ARInv ON TimeEnt.TimeEntryInvID = ARInv.InvoiceID  
LEFT OUTER JOIN LawInf ON LawInf.LawyerID = TimeEnt.LawyerID  
LEFT OUTER JOIN ActCode ON TimeEnt.TimeEntryActivity = ActCode.ActivityCodesID  
LEFT OUTER JOIN TaskList ON TimeEnt.AreaOfLawID = TaskList.TaskListID AND TaskList.TaskListCategory=1 AND TaskListNickName<>'BW'
INNER JOIN Zzzz_vView_Invoice_Batch_Assigned AS IBA ON IBA.Invoice_ID = ARInv.InvoiceID  
LEFT OUTER JOIN CTE_SingleLine_Item_Invoices AS SLI_Invs ON SLI_Invs.InvoiceID = TimeEnt.TimeEntryInvID AND SLI_Invs.EntryType='T'  
  
WHERE 0=0  
AND dbo.TranIDX.TranIndexStatus = 0  
AND TimeEnt.TimeEntryInvID<>0  
AND TranIDX.TranIndexEntryType IN (1,2,3,200,300,301,400,302,401,998,999,801,803)  
--AND TimeEnt.EntryID NOT IN (SELECT EntryID FROM CTE_Tax_WO_Invs)
AND TimeEnt.EntryID NOT IN (SELECT EntryID FROM CTE_AfterCutoff_WO_Entries)
AND (ISNULL(ARInv.ARInvoiceDate, TimeEnt.TimeEntryInvDate) / 10000) IN (2004, 2005, 2006, 2007, 2008, 2009, 2010)
  
UNION ALL  
  
SELECT GBAlloc.MatterID AS [Matter-Key]
, LTRIM(RTRIM(MattInf.MatterInfoMatterNum)) AS [Matter File#]  
, ISNULL(ARInv.ARInvoiceDate,GBAlloc.GBankAllocInfInvDate) AS [Invoice Date]  
, LTRIM(RTRIM(GBAlloc.GBankAllocInfInvNumber)) AS [Invoice#]  
, GBAlloc.GBankAllocInfInvID AS [Invoice Identifier]  
, '' AS [Client Name]  
, '' AS [Matter Name]  
, '' AS [Matter Status]  
, '' AS [Time Keeper]  
, (CASE WHEN GBankAllocInfEntryType IN (1400,1600,1650,6500,2000,2001) OR ISNULL(SLI_Invs.InvoiceID,0)>0 THEN 'Expense' --- 2000,2001 are For Transaction Levy Records  
    WHEN GBankAllocInfEntryType=1700 THEN 'Expense GST'   
    WHEN GBankAllocInfEntryType=1701 THEN 'Expense STax'   
    WHEN GBankAllocInfEntryType IN (1898,1899) THEN 'Expense Writeoff'  
    WHEN GBankAllocInfEntryType=1803 THEN 'Expense GST Writeoff'   
    WHEN GBankAllocInfEntryType IN (1801,1802) THEN 'Expense STax Writeoff'   
    WHEN GBankAllocInfEntryType=2002 THEN 'Expense Admin Fee' END  
  ) AS [Entry Type]  
, GBAlloc.GBankAllocInfAllocID AS [Transaction Identifier]  
, '' AS [Rate-Type]  
, TranIDX.TranIndexDate AS [Entry Date]  
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesNickname)), N'') AS [ActivityCode]  
, '' AS [Task Code/Expense Code]  
, '' AS [Task Name/Expense Name]  
, LTRIM(RTRIM(CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(GBAlloc.GBankAllocInfExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),GBAlloc.GBankAllocInfExplanation)) ELSE ISNULL(GBAlloc.GBankAllocInfExplanation, ActCode.ActivityCodesName) END)) AS [Description]  
, '' AS [Notes]  
, CONVERT(DECIMAL(18,2),CASE WHEN (GBAlloc.GBankAllocInfQuantity = 0) THEN 1 ELSE GBAlloc.GBankAllocInfQuantity END) AS [Hours/Quantity]  
, CONVERT(DECIMAL(18,2),CASE WHEN (GBAlloc.GBankAllocInfRate = 0) THEN GBAlloc.GBankAllocInfAmount ELSE GBAlloc.GBankAllocInfRate END) AS [Rate/Price]  
, '' AS [Billing-Type]  
, 0 AS [Fees Owed]
, (CASE WHEN GBankAllocInfEntryType IN (1400,1600,1650,6500,2000,2001,1898,1899) OR ISNULL(SLI_Invs.InvoiceID,0)>0 THEN CONVERT(DECIMAL(18,2),GBAlloc.GBankAllocInfAmount) ELSE 0 END) AS [Cost Owed]
, 0 AS [Finance Charge]
, 0 AS [Fee Tax1]
, (CASE WHEN ISNULL(SLI_Invs.InvoiceID,0)>0 THEN 0 ELSE (CASE WHEN GBankAllocInfEntryType IN (1700,1803)  THEN CONVERT(DECIMAL(18,2),GBAlloc.GBankAllocInfAmount) ELSE 0 END) END) AS [Cost Tax1]
, 0 AS [Fee Tax2]
, (CASE WHEN ISNULL(SLI_Invs.InvoiceID,0)>0 THEN 0 ELSE (CASE WHEN GBankAllocInfEntryType IN (1701,1801,1802) THEN CONVERT(DECIMAL(18,2),GBAlloc.GBankAllocInfAmount) ELSE 0 END) END) AS [Cost Tax2]
, CONVERT(DECIMAL(18,2),GBAlloc.GBankAllocInfAmount) AS [AR Balance]  
, '' AS [Comment for Analyst]  
, CASE WHEN (GBankAllocInfEntryType = 1600) THEN 'Soft' ELSE 'Hard' END AS [Hard/Soft]  
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesName)), N'') AS [ActivityCodesName]  
, '' AS [TaskListName]  
, CONVERT(NVARCHAR(500),ISNULL((CASE WHEN GBankAllocInfEntryType=2000 THEN 'Real Estate' WHEN GBankAllocInfEntryType=2001 THEN 'Civil Litigation' END),'')) AS [Type_Of_TransactionLevy]  
, ARInv.ARInvoiceInvNumber AS [Original Invoice#]
, IBA.Batch_Number  
  
FROM GBAlloc  
INNER JOIN dbo.TranIDX ON dbo.TranIDX.TranIndexSequenceID = dbo.GBAlloc.GBankAllocInfAllocID  
INNER JOIN MattInf ON GBAlloc.MatterID = MattInf.MatterID  
INNER JOIN ARInv ON GBAlloc.GBankAllocInfInvID = ARInv.InvoiceID  
LEFT OUTER JOIN ActCode ON GBAlloc.GBankAllocInfActivityID = ActCode.ActivityCodesID  
INNER JOIN Zzzz_vView_Invoice_Batch_Assigned AS IBA ON IBA.Invoice_ID = ARInv.InvoiceID  
LEFT OUTER JOIN CTE_SingleLine_Item_Invoices AS SLI_Invs ON SLI_Invs.InvoiceID = GBAlloc.GBankAllocInfInvID AND SLI_Invs.EntryType='E'  
  
WHERE 0=0  
AND GBankAllocInfStatus=0  
AND GBankAllocInfInvNumber<>0  
--AND GBankAllocInfEntryType IN (1400,1600,1650,6500,2000,2001,2002,1700,1701,1898,1899,1803,1801,1802)
AND GBankAllocInfEntryType IN (1400,1600,1650,6500,2000,2001,2002,1700,1701)  
AND (ISNULL(ARInv.ARInvoiceDate,GBAlloc.GBankAllocInfInvDate) / 10000) IN (2004, 2005, 2006, 2007, 2008, 2009, 2010)


GO


IF object_ID(N'[dbo].[09_Matterwise_Timekeeper_Rate]') IS NOT NULL 
           DROP VIEW [dbo].[09_Matterwise_Timekeeper_Rate]
GO

CREATE   VIEW [dbo].[09_Matterwise_Timekeeper_Rate]
AS
SELECT
 matter.MatterID,
 LTRIM(RTRIM(matter.[Matter File #])) AS MatterFileNumber,
 LTRIM(RTRIM(matter.[Matter Name])) AS MatterName,
 LTRIM(RTRIM(matter.Status)) AS Status,  --New
 rate.RateID,
 LTRIM(RTRIM(rate.RateInfName)) AS RateInfName,
 LTRIM(RTRIM(rate.RateInfNickName)) AS RateInfNickName,
 LTRIM(RTRIM(rate.LawInfLawyerName)) AS LawInfLawyerName,
 CONVERT(DECIMAL(18,2),rate.LawRateAmount) AS LawRateAmount,
 CONVERT(DECIMAL(18,2),matter.MatterInfoDefRateAmt) AS MatterInfoDefRateAmt,
 LTRIM(RTRIM(rate.LawyerID)) AS LawyerID,
 rate.LawRateInternalAmount as [Effective Date], 
 LTRIM(RTRIM(rate.LawInfNickName)) AS LawInfNickName,
 LTRIM(RTRIM(rate.LawInfInitials)) AS LawInfInitials,
 '' as CosmoLexTimekeeperRateLevel
FROM [02_Matter] AS matter
LEFT OUTER JOIN [Zzzz_View_Lawyerwise_RateInfoLookup] AS rate ON matter.MatterInfoDefRateType = rate.RateID
WHERE matter.Status<>'INACTIVE'

GO


IF object_ID(N'[dbo].[0004_tabs_TimeKeeper]') IS NOT NULL 
           DROP VIEW [dbo].[0004_tabs_TimeKeeper]
GO

-- 0004_tabs_TimeKeeper
CREATE   VIEW dbo.[0004_tabs_TimeKeeper] AS
SELECT * FROM dbo.vw_Adapter_TimeKeeper;

GO


IF object_ID(N'[dbo].[10_Matterwise_Override_Rates]') IS NOT NULL 
           DROP VIEW [dbo].[10_Matterwise_Override_Rates]
GO

CREATE   VIEW [dbo].[10_Matterwise_Override_Rates]
AS
SELECT CL.CaseLawyerID
, CL.MatterID AS Matter_Key
, CL.LawyerID
, LTRIM(RTRIM(LI.LawInfNickName)) AS Lawyer_Nick_Name
, CL.TaskID
, LTRIM(RTRIM(CASE WHEN CL.LawyerID>0 THEN TL.TaskListName ELSE AC.ActivityCodesName END)) AS TaskName
, CL.CaseLawyerRateID
, CL.CaseLawyerRateAmt
, CL.CaseLawyerCasePct

FROM CaseLwyr AS CL
LEFT OUTER JOIN LawInf AS LI ON LI.LawyerID = CL.LawyerID
LEFT OUTER JOIN TaskList AS TL ON TL.TaskListID = CL.TaskID
LEFT OUTER JOIN ActCode AS AC ON AC.ActivityCodesID = CL.TaskID

WHERE CL.CaseLawyerRateAmt>0 OR CaseLawyerRateID>0

GO


IF object_ID(N'[dbo].[0005_tabs_Contacts]') IS NOT NULL 
           DROP VIEW [dbo].[0005_tabs_Contacts]
GO

-- 0005_tabs_Contacts
CREATE   VIEW dbo.[0005_tabs_Contacts] AS
SELECT * FROM dbo.vw_Adapter_Contacts;

GO


IF object_ID(N'[dbo].[11_Matter_With_EbillingId]') IS NOT NULL 
           DROP VIEW [dbo].[11_Matter_With_EbillingId]
GO

CREATE   VIEW [dbo].[11_Matter_With_EbillingId]
AS 
SELECT DISTINCT MattInf.MatterID
, ISNULL(LTRIM(RTRIM(MattInf.MatterInfoMatterNum)),'') AS MatterInfoMatterNum
, ISNULL(LTRIM(RTRIM(LnkCstTb.Template)),'') AS Template
, ISNULL(LTRIM(RTRIM(CustTab.TabName)),'') AS TabName
, ISNULL(LTRIM(RTRIM(CustTab.TabDescription)),'') AS TabDescription
, LnkCstfL.FieldID
, ISNULL(LTRIM(RTRIM(LnkCstfL.FieldValue)),'') AS FieldValue
 
FROM LnkCstfL 
INNER JOIN LnkCstTb ON LnkCstfL.LinkID = LnkCstTb.LinkID 
INNER JOIN MattInf ON LnkCstTb.LnkEntID = MattInf.MatterID 
LEFT OUTER JOIN CustTab ON CustTab.TabID = LnkCstTb.TabID

WHERE 0=0
AND (LnkCstfL.FieldValue > '')

GO


IF object_ID(N'[dbo].[0006_tabs_TransCode]') IS NOT NULL 
           DROP VIEW [dbo].[0006_tabs_TransCode]
GO

-- 0006_tabs_TransCode
CREATE   VIEW dbo.[0006_tabs_TransCode] AS
SELECT * FROM dbo.vw_Adapter_TransCode;

GO


IF object_ID(N'[dbo].[12_Matter_SplitBilling]') IS NOT NULL 
           DROP VIEW [dbo].[12_Matter_SplitBilling]
GO

CREATE   VIEW [dbo].[12_Matter_SplitBilling]
as
SELECT   dbo.MattInf.MatterID AS [Parent Matter ID]
		, LTRIM(RTRIM(dbo.MattInf.MatterInfoMatterNum)) AS [Parent Matter No]
		, LTRIM(RTRIM(dbo.MattInf.MatterInfoFileDesc)) AS [Parent Matter Description]
		, MattInf_1.MatterID AS [Sub Matter ID]
		, LTRIM(RTRIM(MattInf_1.MatterInfoMatterNum)) AS [Sub Matter No]
		, LTRIM(RTRIM(MattInf_1.MatterInfoFileDesc)) AS [Sub Matter Description]
		, dbo.Party.PartyFeePercent
		, dbo.Party.PartyDisbPercent
FROM   dbo.MattInf INNER JOIN
       dbo.Party ON dbo.MattInf.MatterID = dbo.Party.MatterID INNER JOIN
       dbo.MattInf AS MattInf_1 ON dbo.Party.PartySplitMatterID = MattInf_1.MatterID

GO


IF object_ID(N'[dbo].[0007_tabs_TaskCode]') IS NOT NULL 
           DROP VIEW [dbo].[0007_tabs_TaskCode]
GO

-- 0007_tabs_TaskCode
CREATE   VIEW dbo.[0007_tabs_TaskCode] AS
SELECT * FROM dbo.vw_Adapter_TaskCode;

GO


IF object_ID(N'[dbo].[13_Explanation_Codes]') IS NOT NULL 
           DROP VIEW [dbo].[13_Explanation_Codes]
GO

CREATE   VIEW [dbo].[13_Explanation_Codes]
AS

WITH CTE_ActCode_Flag_Actual AS
(
SELECT *
, (CASE WHEN ActivityCodesFlags>768 THEN ActivityCodesFlags-768 
		WHEN ActivityCodesFlags BETWEEN 512 AND 768 THEN ActivityCodesFlags-512 
		WHEN ActivityCodesFlags BETWEEN 256 AND 512 THEN ActivityCodesFlags-256 ELSE ActivityCodesFlags END) AS ActivityCodesFlags_Actual

FROM ActCode 
)

SELECT  ISNULL(LTRIM(RTRIM(AC.ActivityCodesNickname)), N'') AS Expense_Code
	  , ISNULL(LTRIM(RTRIM(AC.ActivityCodesName)), N'') AS Expense_Code_Name
	  , AC.ActivityCodesStatus 
	  , (CASE AC.ActivityCodesStatus WHEN 0 THEN 'Active' WHEN 1 THEN 'Inactive' WHEN 2 THEN 'Archived' END) AS ActivityCodesStatus_Desc
	  , MAX(GBAlloc.GBankAllocInfInvDate) AS LastTransDate
	  , (CASE WHEN Actual.ActivityCodesFlags_Actual IN (8,24,9,40,56,41) THEN 'Expense Entries'
		WHEN Actual.ActivityCodesFlags_Actual IN (12,28,13,45,60,44) THEN 'All Entries'
		WHEN Actual.ActivityCodesFlags_Actual IN (4) THEN 'Time Entries' END) AS Categorization
	 , dbo.GLAcct.GLAccountNickName
	 , dbo.GLAcct.GLAccountAcctName
	 , AC.ActivityCodesRateAmt AS [Unit Price]
	 , (CASE WHEN AC.ActivityCodesFlags IN (9,13) OR AC.ActivityCodesFlags>40 THEN 'True' ELSE 'False' END) AS [Group similar charges for invoice printing]
	 ,AC.ActivityCodesID as id
	 ,View_All_Codes.UsedInTime
	  ,View_All_Codes.UsedInExpense
FROM dbo.ActCode AS AC
INNER JOIN CTE_ActCode_Flag_Actual AS Actual ON AC.ActivityCodesID = Actual.ActivityCodesID
LEFT OUTER JOIN dbo.GBAlloc ON dbo.GBAlloc.GBankAllocInfActivityID = AC.ActivityCodesID
LEFT OUTER JOIN dbo.GLAcct on dbo.GLAcct.GLAcctID=AC.GLID
LEFT OUTER JOIN View_All_Codes ON AC.ActivityCodesID =View_All_Codes.id AND ISNULL(LTRIM(RTRIM(AC.ActivityCodesNickname)), N'') = View_All_Codes.Expense_Code

WHERE AC.ActivityCodesStatus=0
AND CONCAT(ISNULL(View_All_Codes.UsedInTime,''),ISNULL(View_All_Codes.UsedInExpense,''))<>''
AND ISNULL(LTRIM(RTRIM(AC.ActivityCodesNickname)), N'') NOT IN ('WU','WD')

GROUP BY ISNULL(LTRIM(RTRIM(AC.ActivityCodesNickname)), N''), ISNULL(LTRIM(RTRIM(AC.ActivityCodesName)), N''), AC.ActivityCodesStatus, Actual.ActivityCodesFlags_Actual,dbo.GLAcct.GLAccountNickName
	 , dbo.GLAcct.GLAccountAcctName, AC.ActivityCodesRateAmt, AC.ActivityCodesFlags, AC.ActivityCodesID,View_All_Codes.UsedInTime
	  ,View_All_Codes.UsedInExpense


GO


IF object_ID(N'[dbo].[0008_tabs_ClientRate]') IS NOT NULL 
           DROP VIEW [dbo].[0008_tabs_ClientRate]
GO

-- 0008_tabs_ClientRate
CREATE   VIEW dbo.[0008_tabs_ClientRate] AS
SELECT * FROM dbo.vw_Adapter_ClientRate;

GO


IF object_ID(N'[dbo].[14_Time]') IS NOT NULL 
           DROP VIEW [dbo].[14_Time]
GO

CREATE       VIEW [dbo].[14_Time]
AS
WITH CTE_Explanation 
as
(
SELECT EntryID,case when isnull(TimeEntryExplanation,'')='' then dbo.ActCode.ActivityCodesName else case when CONVERT(NVARCHAR(10),left(LTRIM(RTRIM(TimeEntryExplanation)),len(dbo.ActCode.ActivityCodesName)))=CONVERT(NVARCHAR(10),LTRIM(RTRIM(dbo.ActCode.ActivityCodesName))) then TimeEntryExplanation else CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),' ',CONVERT(NVARCHAR(MAX),TimeEnt.TimeEntryExplanation))end end as updated_Explanation
from dbo.TimeEnt
inner join dbo.ActCode ON dbo.TimeEnt.TimeEntryActivity = dbo.ActCode.ActivityCodesID
where dbo.ActCode.ActivityCodesName is not null
)
SELECT 
 dbo.TimeEnt.EntryID AS [Time-Key]
,LTRIM(RTRIM(CASE WHEN (dbo.MATTINF.MatterInfoStatus = 0) THEN dbo.MATTINF.MatterInfoMatterNum ELSE SUBSTRING(dbo.MATTINF.MatterInfoMatterNum, 3, 15) END)) AS [Matter File#]
 , LTRIM(RTRIM(dbo.ClntInf.ClientInfoSortName)) AS [Client Name]
 , ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoFileDesc)), N'') AS [Matter name]
 , '' as [Matter Status]
 , CASE WHEN dbo.TimeEnt.TimeEntryDate <> 0 THEN CONVERT(char(10), CONVERT(date, CONVERT(char(8), dbo.TimeEnt.TimeEntryDate)), 110) ELSE '' END AS [Date]
 , LTRIM(RTRIM(LawInf_1.LawInfLawyerName)) AS [Timekeeper-Name]
 , CONVERT(DECIMAL(18, 2),dbo.TimeEnt.TimeEntryActualRate) AS [Rate]
 , ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesName)), '') AS [ActivityCode]
 , ISNULL(LTRIM(RTRIM(dbo.TaskList.TaskListNickName)), '') AS [TaskCode]
 , REPLACE(LTRIM(RTRIM(dbo.TaskList.TaskListName)),'Billable Work', 'Billable') AS [Task-Name]  
 , ISNULL(LTRIM(RTRIM(CTE_Explanation.updated_Explanation)), LTRIM(RTRIM(dbo.TimeEnt.TimeEntryExplanation))) as [Description]
 , '' AS [Notes]
 , (CASE WHEN dbo.TaskList.TaskListCategory = 1 THEN 'Billable'
		WHEN dbo.TaskList.TaskListCategory = 1000 THEN 'Write Up/Down'
		WHEN dbo.TaskList.TaskListCategory = 2000 THEN 'Non-Billable'
		WHEN dbo.TaskList.TaskListCategory = 3000 THEN 'No Charge' ELSE CONVERT(NVARCHAR(MAX),dbo.TaskList.TaskListCategory) END) AS [Billing-Type]
 , '' as [Billed-Hours]
 , '' as [Billed-Minutes]
 , CONVERT(DECIMAL(18, 2),CASE WHEN (LEN(dbo.TimeEnt.TimeEntryActualHours) <> 10) THEN CAST(dbo.TimeEnt.TimeEntryActualHours / 3600.0 AS decimal(18, 6)) ELSE 0 END) AS [Total-Billed-Hours]
 , dbo.MattInf.MatterInfoGSTFees AS [Tax1]
 , dbo.MattInf.MatterInfoSalesTaxFees AS [Tax2]
 ,'' AS [Rate-Type]
 , CONVERT(DECIMAL(18, 2),dbo.TimeEnt.TimeEntryAmount) AS [Amount]

 --Additional Columns
,dbo.MattInf.MatterID, dbo.ClntInf.ClientInfoClientNum, dbo.TimeEnt.TimeEntryDate
, CONVERT(DECIMAL(18, 2),dbo.TimeEnt.TimeEntryActualHours) AS TimeEntryActualHours, CONVERT(DECIMAL(18, 2),CASE WHEN (dbo.TaskList.TaskListCategory = 2000) THEN dbo.TimeEnt.TimeEntryAmount ELSE 0 END) AS [NBW $], CONVERT(DECIMAL(18, 2),CASE WHEN (dbo.TaskList.TaskListCategory = 2000) AND 
 (LEN(dbo.TimeEnt.TimeEntryActualHours) <> 10) THEN CAST(dbo.TimeEnt.TimeEntryActualHours / 3600.0 AS decimal(18, 6)) ELSE 0 END) AS [NBW Hrs], CONVERT(DECIMAL(18, 2),CASE WHEN (dbo.TaskList.TaskListCategory = 1) 
 THEN dbo.TimeEnt.TimeEntryAmount ELSE 0 END) AS BW$, CONVERT(DECIMAL(18, 2),CASE WHEN (dbo.TaskList.TaskListCategory = 1) AND (LEN(dbo.TimeEnt.TimeEntryActualHours) <> 10) 
 THEN CAST(dbo.TimeEnt.TimeEntryActualHours / 3600.0 AS decimal(18, 6)) ELSE 0 END) AS [BW Hrs], CONVERT(DECIMAL(18, 2),CASE WHEN (dbo.TaskList.TaskListCategory = 1000) 
 THEN dbo.TimeEnt.TimeEntryAmount ELSE 0 END) AS [ADJ $], CONVERT(DECIMAL(18, 2),CASE WHEN (dbo.TaskList.TaskListCategory = 1000) AND (LEN(dbo.TimeEnt.TimeEntryActualHours) <> 10) 
 THEN CAST(dbo.TimeEnt.TimeEntryActualHours / 3600.0 AS decimal(18, 6)) ELSE 0 END) AS [ADJ Hrs]
 --, (CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(TimeEnt.TimeEntryExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),TimeEnt.TimeEntryExplanation)) ELSE ISNULL(TimeEnt.TimeEntryExplanation, ActCode.ActivityCodesName) END) AS TimeEntryExplanation
 --, LTRIM(ISNULL(dbo.ActCode.ActivityCodesName, '') + ' ' + dbo.TimeEnt.TimeEntryExplanation) AS TimeEntryExplanation
  , ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesNickname)), '') AS [Activity Codes]
  ,LTRIM(RTRIM(dbo.TimeEnt.TimeEntryExplanation)) AS   TimeEntryExplanation
  , dbo.TimeEnt.TimeEntryHoldFlag , dbo.TaskList.TaskListCategory AS TaskListCategory_Code
  , CONVERT(DECIMAL(18, 2),dbo.TimeEnt.TimeEntryInternalRate) AS TimeEntryInternalRate, dbo.TimeEnt.TimeEntryTaxStatus, dbo.MattInf.MatterInfoFeeDiscSrchg, 
 dbo.MattInf.MatterInfoFeeDiscSrchgPct, dbo.MattInf.MatterInfoFeeDiscSrchgDesc, dbo.MattInf.MatterInfoDefGSTCat
 , LTRIM(RTRIM(dbo.MattInf.MatterInfoMatterNum)) AS MatterFileNumberOrig
 , dbo.MattInf.MatterID AS [Matter-Key]
FROM dbo.ClntInf RIGHT OUTER JOIN
 dbo.MattInf ON dbo.ClntInf.ClientInfoClientID = dbo.MattInf.ClientInfoClientID RIGHT OUTER JOIN
 dbo.LawInf AS LawInf_1 INNER JOIN
 dbo.TimeEnt ON LawInf_1.LawyerID = dbo.TimeEnt.LawyerID LEFT OUTER JOIN
 dbo.TaskList ON dbo.TimeEnt.AreaOfLawID = dbo.TaskList.TaskListID ON dbo.MattInf.MatterID = dbo.TimeEnt.MatterID LEFT OUTER JOIN
 dbo.ActCode ON dbo.TimeEnt.TimeEntryActivity = dbo.ActCode.ActivityCodesID
 left outer join CTE_Explanation on dbo.TimeEnt.EntryID = CTE_Explanation.EntryID
 WHERE (dbo.TimeEnt.TimeEntryInvID = 0) AND (dbo.TimeEnt.TimeEntryStatus = 0) 
 AND (dbo.TimeEnt.MatterID IS NOT NULL) AND (dbo.TimeEnt.TimeEntryHoldFlag = 0) 
 AND (dbo.MattInf.MatterID IS NOT NULL)
 AND dbo.MattInf.MatterInfoStatus<>2

GO


IF object_ID(N'[dbo].[0009_tabs_ClientCustomField]') IS NOT NULL 
           DROP VIEW [dbo].[0009_tabs_ClientCustomField]
GO

-- 0009_tabs_ClientCustomField
CREATE   VIEW dbo.[0009_tabs_ClientCustomField] AS
SELECT * FROM dbo.vw_Adapter_ClientCustomField;

GO


IF object_ID(N'[dbo].[15_Time_HoldFlag]') IS NOT NULL 
           DROP VIEW [dbo].[15_Time_HoldFlag]
GO

CREATE   VIEW [dbo].[15_Time_HoldFlag]
AS
WITH CTE_Explanation 
as
(
SELECT EntryID,case when isnull(TimeEntryExplanation,'')='' then dbo.ActCode.ActivityCodesName else case when CONVERT(NVARCHAR(10),left(LTRIM(RTRIM(TimeEntryExplanation)),len(dbo.ActCode.ActivityCodesName)))=CONVERT(NVARCHAR(10),LTRIM(RTRIM(dbo.ActCode.ActivityCodesName))) then TimeEntryExplanation else CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),' ',CONVERT(NVARCHAR(MAX),TimeEnt.TimeEntryExplanation))end end as updated_Explanation
from dbo.TimeEnt
inner join dbo.ActCode ON dbo.TimeEnt.TimeEntryActivity = dbo.ActCode.ActivityCodesID
where dbo.ActCode.ActivityCodesName is not null
)
SELECT 
 dbo.TimeEnt.EntryID AS [Time-Key]
, dbo.MattInf.MatterID AS [Matter-Key]
,LTRIM(RTRIM(CASE WHEN (dbo.MATTINF.MatterInfoStatus = 0) THEN dbo.MATTINF.MatterInfoMatterNum ELSE SUBSTRING(dbo.MATTINF.MatterInfoMatterNum, 3, 15) END)) AS [Matter File#]
 , LTRIM(RTRIM(dbo.ClntInf.ClientInfoSortName)) AS [Client Name]
 , ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoFileDesc)), N'') AS [Matter name]
 , '' as [Matter Status]
 , CASE WHEN dbo.TimeEnt.TimeEntryDate <> 0 THEN CONVERT(char(10), CONVERT(date, CONVERT(char(8), dbo.TimeEnt.TimeEntryDate)), 110) ELSE '' END AS [Date]
 , LTRIM(RTRIM(LawInf_1.LawInfLawyerName)) AS [Timekeeper-Name]
 , CONVERT(DECIMAL(18, 2),dbo.TimeEnt.TimeEntryActualRate) AS [Rate]
 , ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesName)), '') AS [ActivityCode]
 , ISNULL(LTRIM(RTRIM(dbo.TaskList.TaskListNickName)), '') AS [TaskCode]
 , REPLACE(LTRIM(RTRIM(dbo.TaskList.TaskListName)),'Billable Work', 'Billable') AS [Task-Name]  
 , ISNULL(LTRIM(RTRIM(CTE_Explanation.updated_Explanation)), LTRIM(RTRIM(dbo.TimeEnt.TimeEntryExplanation))) as [Description]
 , '' AS [Notes]
 , (CASE WHEN dbo.TaskList.TaskListCategory = 1 THEN 'Billable'
		WHEN dbo.TaskList.TaskListCategory = 1000 THEN 'Write Up/Down'
		WHEN dbo.TaskList.TaskListCategory = 2000 THEN 'Non-Billable'
		WHEN dbo.TaskList.TaskListCategory = 3000 THEN 'No Charge' ELSE CONVERT(NVARCHAR(MAX),dbo.TaskList.TaskListCategory) END) AS [Billing-Type]
 , '' as [Billed-Hours]
 , '' as [Billed-Minutes]
 , CONVERT(DECIMAL(18, 2),CASE WHEN (LEN(dbo.TimeEnt.TimeEntryActualHours) <> 10) THEN CAST(dbo.TimeEnt.TimeEntryActualHours / 3600.0 AS decimal(18, 6)) ELSE 0 END) AS [Total-Billed-Hours]
 , dbo.MattInf.MatterInfoGSTFees AS [Tax1]
 , dbo.MattInf.MatterInfoSalesTaxFees AS [Tax2]
 ,'' AS [Rate-Type]
 , CONVERT(DECIMAL(18, 2),dbo.TimeEnt.TimeEntryAmount) AS [Amount]

,dbo.MattInf.MatterID, dbo.ClntInf.ClientInfoClientNum, dbo.TimeEnt.TimeEntryDate
, CONVERT(DECIMAL(18, 2),dbo.TimeEnt.TimeEntryActualHours) AS TimeEntryActualHours, CONVERT(DECIMAL(18, 2),CASE WHEN (dbo.TaskList.TaskListCategory = 2000) THEN dbo.TimeEnt.TimeEntryAmount ELSE 0 END) AS [NBW $], CONVERT(DECIMAL(18, 2),CASE WHEN (dbo.TaskList.TaskListCategory = 2000) AND 
 (LEN(dbo.TimeEnt.TimeEntryActualHours) <> 10) THEN CAST(dbo.TimeEnt.TimeEntryActualHours / 3600.0 AS decimal(18, 6)) ELSE 0 END) AS [NBW Hrs], CONVERT(DECIMAL(18, 2),CASE WHEN (dbo.TaskList.TaskListCategory = 1) 
 THEN dbo.TimeEnt.TimeEntryAmount ELSE 0 END) AS BW$, CONVERT(DECIMAL(18, 2),CASE WHEN (dbo.TaskList.TaskListCategory = 1) AND (LEN(dbo.TimeEnt.TimeEntryActualHours) <> 10) 
 THEN CAST(dbo.TimeEnt.TimeEntryActualHours / 3600.0 AS decimal(18, 6)) ELSE 0 END) AS [BW Hrs], CONVERT(DECIMAL(18, 2),CASE WHEN (dbo.TaskList.TaskListCategory = 1000) 
 THEN dbo.TimeEnt.TimeEntryAmount ELSE 0 END) AS [ADJ $], CONVERT(DECIMAL(18, 2),CASE WHEN (dbo.TaskList.TaskListCategory = 1000) AND (LEN(dbo.TimeEnt.TimeEntryActualHours) <> 10) 
 THEN CAST(dbo.TimeEnt.TimeEntryActualHours / 3600.0 AS decimal(18, 6)) ELSE 0 END) AS [ADJ Hrs]
 --, (CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(TimeEnt.TimeEntryExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),TimeEnt.TimeEntryExplanation)) ELSE ISNULL(TimeEnt.TimeEntryExplanation, ActCode.ActivityCodesName) END) AS TimeEntryExplanation
 --, LTRIM(ISNULL(dbo.ActCode.ActivityCodesName, '') + ' ' + dbo.TimeEnt.TimeEntryExplanation) AS TimeEntryExplanation
  , ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesNickname)), '') AS [Activity Codes]
  ,LTRIM(RTRIM(dbo.TimeEnt.TimeEntryExplanation)) AS   TimeEntryExplanation
  , dbo.TimeEnt.TimeEntryHoldFlag , dbo.TaskList.TaskListCategory AS TaskListCategory_Code
  , CONVERT(DECIMAL(18, 2),dbo.TimeEnt.TimeEntryInternalRate) AS TimeEntryInternalRate, dbo.TimeEnt.TimeEntryTaxStatus, dbo.MattInf.MatterInfoFeeDiscSrchg, 
 dbo.MattInf.MatterInfoFeeDiscSrchgPct, dbo.MattInf.MatterInfoFeeDiscSrchgDesc, dbo.MattInf.MatterInfoDefGSTCat
 , LTRIM(RTRIM(dbo.MattInf.MatterInfoMatterNum)) AS MatterFileNumberOrig
FROM dbo.ClntInf RIGHT OUTER JOIN
 dbo.MattInf ON dbo.ClntInf.ClientInfoClientID = dbo.MattInf.ClientInfoClientID RIGHT OUTER JOIN
 dbo.LawInf AS LawInf_1 INNER JOIN
 dbo.TimeEnt ON LawInf_1.LawyerID = dbo.TimeEnt.LawyerID LEFT OUTER JOIN
 dbo.TaskList ON dbo.TimeEnt.AreaOfLawID = dbo.TaskList.TaskListID ON dbo.MattInf.MatterID = dbo.TimeEnt.MatterID LEFT OUTER JOIN
 dbo.ActCode ON dbo.TimeEnt.TimeEntryActivity = dbo.ActCode.ActivityCodesID
 left outer join CTE_Explanation on dbo.TimeEnt.EntryID = CTE_Explanation.EntryID
WHERE (dbo.TimeEnt.TimeEntryInvID = 0) 
AND (dbo.TimeEnt.TimeEntryStatus = 0) 
AND (dbo.TimeEnt.MatterID IS NOT NULL) 
--AND (dbo.TimeEnt.TimeEntryHoldFlag = 0) 
AND (dbo.MattInf.MatterID IS NOT NULL)
AND dbo.MattInf.MatterInfoStatus<>2

GO


IF object_ID(N'[dbo].[0010_tabs_Relation]') IS NOT NULL 
           DROP VIEW [dbo].[0010_tabs_Relation]
GO

-- 010_tabs_Relation
CREATE   VIEW dbo.[0010_tabs_Relation] AS
SELECT * FROM dbo.vw_Adapter_Relation;

GO


IF object_ID(N'[dbo].[16_All_EXP_verify]') IS NOT NULL 
           DROP VIEW [dbo].[16_All_EXP_verify]
GO

CREATE   VIEW [dbo].[16_All_EXP_verify]
AS
SELECT 
dbo.GBAlloc.GBankAllocInfAllocID AS [Expense-Key]
, dbo.MattInf.MatterID AS [Matter-Key]
,LTRIM(RTRIM(CASE WHEN (dbo.MATTINF.MatterInfoStatus = 0) THEN dbo.MATTINF.MatterInfoMatterNum ELSE SUBSTRING(dbo.MATTINF.MatterInfoMatterNum, 3, 15) END)) AS [Matter File#]
, LTRIM(RTRIM(dbo.ClntInf.ClientInfoSortName)) AS [Client Name]
, ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoFileDesc)), N'') AS [Matter Name]
, dbo.MattInf.MatterInfoStatus AS [Matter Status]
, LTRIM(RTRIM(dbo.LawInf.LawInfLawyerName)) AS [Timekeeper-Name]
, 'Billable' AS [Billing-Type]
, case when dbo.TranIDX.TranIndexDate<>0 then CONVERT(char(10), CONVERT(datetime, CONVERT(char(8), dbo.TranIDX.TranIndexDate)), 110) else '' end AS [Date]
, CONVERT(DECIMAL(18,2),CASE WHEN (GBankAllocInfQuantity = 0) THEN 1 ELSE GBankAllocInfQuantity END) AS Quantity
, CONVERT(DECIMAL(18,2),CASE WHEN (GBankAllocInfRate = 0) THEN GBankAllocInfAmount ELSE GBankAllocInfRate END) AS Price
, dbo.MattInf.MatterInfoGSTDisbs as [Tax1-Rate]
, dbo.MattInf.MatterInfoSalesTaxDisbs AS [Tax2-Rate]
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesNickname)), N'') as [ExpenseCode]
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesName)), N'') AS [Expense-Name]
,LTRIM(RTRIM((CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(GBAlloc.GBankAllocInfExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),GBAlloc.GBankAllocInfExplanation)) ELSE ISNULL(GBAlloc.GBankAllocInfExplanation, ActCode.ActivityCodesName) END))) AS [Description]
,CASE WHEN (GBankAllocInfEntryType = 1600) THEN '' ELSE 'Migrated Hard Cost' END AS [Notes]
, CONVERT(DECIMAL(18,2),CASE WHEN (dbo.GBAlloc.GBankAllocInfHoldFlag = 0) AND 
 (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) 
 THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END) AS Amount
 
, dbo.ClntInf.ClientInfoClientID, dbo.ClntInf.ClientInfoClientNum,  dbo.MattInf.MatterID AS [Matter ID]
, LTRIM(RTRIM(dbo.MattInf.MatterInfoMatterNum)) AS MatterFileNumberOrig
, dbo.GBAlloc.GBankAllocInfGSTCat, ISNULL(LTRIM(RTRIM(dbo.GBComm.GBankCommInfPaidTo)), '') AS [Paid To]
,LTRIM(RTRIM(dbo.GLAcct.GLAccountNickName)) as GLNickName,LTRIM(RTRIM(dbo.GLAcct.GLAccountAcctName)) as GLName
, CASE WHEN (GBankAllocInfEntryType = 1600) THEN 'Soft' ELSE 'Hard' END AS [Hard/Soft]
, dbo.GBAlloc.GBankAllocInfEntryType , dbo.GBAlloc.GBankAllocInfInvID, dbo.GBAlloc.GBankAllocInfHoldFlag, dbo.MattInf.MatterInfoCreditHold, 
 dbo.GBAlloc.GBankAllocInfTaxStatus
-- , (CASE WHEN isnull(activitycodesflags,'') IN (520,536,12,0,524) THEN 'Non-Taxable' ELSE 'Taxable' END ) AS [Taxable/Non-Taxable]
, (CASE WHEN GBAlloc.GBankAllocInfGSTCat IN (78,110) THEN 'Non-Taxable' ELSE 'Taxable' END) AS [Taxable/Non-Taxable]
FROM dbo.GBComm RIGHT OUTER JOIN
 dbo.TranIDX INNER JOIN
 dbo.GBAlloc ON dbo.TranIDX.TranIndexSequenceID = dbo.GBAlloc.GBankAllocInfAllocID LEFT OUTER JOIN
 dbo.LawInf LEFT OUTER JOIN
 dbo.MattInf LEFT OUTER JOIN
 dbo.ClntInf ON dbo.MattInf.ClientInfoClientID = dbo.ClntInf.ClientInfoClientID ON dbo.LawInf.LawyerID = dbo.MattInf.MatterInfoRespLwyr ON dbo.TranIDX.MatterID = dbo.MattInf.MatterID ON 
 dbo.GBComm.GBankCommInfID = dbo.GBAlloc.GBankAllocInfCheckID LEFT OUTER JOIN
 dbo.ActCode ON dbo.GBAlloc.GBankAllocInfActivityID = dbo.ActCode.ActivityCodesID
 --left outer join CTE_Explanation on dbo.GBAlloc.GBankAllocInfAllocID = CTE_Explanation.GBankAllocInfAllocID
 left outer join dbo.GLAcct on dbo.GBAlloc.GBankAllocInfGLID=dbo.GLAcct.GLAcctID
WHERE (dbo.GBAlloc.GBankAllocInfStatus = 0) 
AND (CASE WHEN (dbo.GBAlloc.GBankAllocInfHoldFlag = 0) AND (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) 
 --OR
 --(dbo.GBAlloc.GBankAllocInfEntryType = 2000) OR
 --(dbo.GBAlloc.GBankAllocInfEntryType = 2001) 
 THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END <> 0) 
AND (dbo.GBAlloc.GBankAllocInfInvID = 0) 
AND (dbo.GBAlloc.GBankAllocInfHoldFlag = 0) 
--AND (dbo.MattInf.MatterInfoStatus = 0)
AND (dbo.MattInf.MatterInfoStatus <>2)

GO


IF object_ID(N'[dbo].[0011_tabs_Vendors]') IS NOT NULL 
           DROP VIEW [dbo].[0011_tabs_Vendors]
GO

-- 0011_tabs_Vendors
CREATE   VIEW dbo.[0011_tabs_Vendors] AS
SELECT * FROM dbo.vw_Adapter_Vendors;

GO


IF object_ID(N'[dbo].[18_AP_Invoices]') IS NOT NULL 
           DROP VIEW [dbo].[18_AP_Invoices]
GO

CREATE   VIEW [dbo].[18_AP_Invoices]
AS
WITH CTE_All_AP_Invs AS
(
SELECT DISTINCT 
  APInv.APInvoiceID AS [Accounts Payable Identifier], APInv.APInvoiceVendorID, APInv.APInvoiceEntryDate, APInv.APInvoiceDueDate, APInv.APInvoiceInvNumr, APInv.APInvoiceExpl
, CONVERT(Decimal(18,2),ISNULL(APInv.APInvoiceTotBasePST,0)) - CONVERT(Decimal(18,2),ISNULL(APInv.APInvoiceTotDisc,0)) AS [Bill Amount]
, CONVERT(Decimal(18,2),ISNULL(APInv.APInvoiceTotGST,0)) AS [Tax1 Amount]
, CONVERT(Decimal(18,2),ISNULL(APInv.APInvoiceTotBasePST,0)) - CONVERT(Decimal(18,2),ISNULL(APInv.APInvoiceTotDisc,0)) + CONVERT(Decimal(18,2),ISNULL(APInv.APInvoiceTotGST,0)) AS [Total Bill Amount]
FROM APInv 
WHERE 0=0
AND APInv.APInvoiceStatus=0
AND CONVERT(Decimal(18,2),ISNULL(APInv.APInvoiceTotBasePST,0)) + CONVERT(Decimal(18,2),ISNULL(APInv.APInvoiceTotGST,0)) - CONVERT(Decimal(18,2),ISNULL(APInv.APInvoiceTotDisc,0)) <> CONVERT(Decimal(18,2),0)
)
,CTE_AP_Tax AS
(
SELECT DISTINCT GBankAllocInfCheckID,GBankAllocInfAmount,[Tax1 Amount]
FROM( 
		select GBankAllocInfCheckID,GBankAllocInfAmount ,CTE_All_AP_Invs.[Tax1 Amount]
		, RANK() OVER (PARTITION BY GBankAllocInfCheckID ORDER BY GBankAllocInfAmount DESC) AS rk
		from GBAlloc 
		left outer join CTE_All_AP_Invs on CTE_All_AP_Invs.[Accounts Payable Identifier]=GBankAllocInfCheckID
	
)t WHERE t.rk=1 --AND GBankAllocInfCheckID='4567'
)
, CTE_AP_Pymnt_B4Cutoff AS
(
SELECT DISTINCT APInv.APInvoiceID AS [Accounts Payable Identifier]
, SUM(CONVERT(Decimal(18,2),ISNULL(GBRcptA.GBankARRcptAllocAmount,0))) AS Payment_Amount_B4CutOff
FROM APInv 
INNER JOIN GBRcptA ON GBRcptA.GBankARRcptAllocInvID = APInv.APInvoiceID
WHERE 0=0
AND APInv.APInvoiceStatus=0
AND CONVERT(Decimal(18,2),ISNULL(APInv.APInvoiceTotBasePST,0)) + CONVERT(Decimal(18,2),ISNULL(APInv.APInvoiceTotGST,0)) - CONVERT(Decimal(18,2),ISNULL(APInv.APInvoiceTotDisc,0)) <> CONVERT(Decimal(18,2),0)
AND GBRcptA.GBankARRcptAllocStatus=0 
AND GBRcptA.GBankARRcptAllocDate<=CONCAT(YEAR(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1)), RIGHT(CONCAT('00',MONTH(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1))),2), RIGHT(CONCAT('00',DAY(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1))),2))
GROUP BY APInv.APInvoiceID
)

, CTE_AP_Out_Invs AS
(
SELECT AAPInvs.[Accounts Payable Identifier]
, LTRIM(RTRIM(Matter.MatterNum_Per_LOC)) AS [MatterFile#]
, AAPInvs.APInvoiceEntryDate AS [Bill Date]
, AAPInvs.APInvoiceDueDate AS [Due Date]
, CONVERT(NVARCHAR(MAX),ISNULL(LTRIM(RTRIM(GLAcct.GLAccountNickName)),'')) AS [Firm Expense COA#]
, (CASE WHEN GBAlloc.GBankAllocInfCheckID IS NOT NULL THEN LTRIM(RTRIM(GLAcct.GLAccountAcctName)) ELSE '' END) AS [Firm Expense COA Description]
, '' AS [Firm Expense Description]
, LTRIM(RTRIM(AAPInvs.APInvoiceInvNumr)) AS [Reference #]
, LTRIM(RTRIM(APVendLi.APVendorListSortName)) AS [Payee]
, LTRIM(RTRIM(AAPInvs.APInvoiceExpl)) AS [Memo]
, '' AS [Memo2]
, CONVERT(Decimal(18,2),AAPInvs.[Bill Amount]) AS [Bill Amount]
--, CONVERT(Decimal(18,2),AAPInvs.[Tax1 Amount]) AS [Tax1 Amount]
, ISNULL(CONVERT(Decimal(18,2),CTE_AP_Tax.[Tax1 Amount]),0) AS [Tax1 Amount]
, 0.00 AS [Tax2 Amount]
, CONVERT(Decimal(18,2),AAPInvs.[Total Bill Amount]) AS [Total Bill Amount]
, CONVERT(Decimal(18,2),ISNULL(GBAlloc.GBankAllocInfAmount,0)) AS COA_Alloc_Amount
, CONVERT(Decimal(18,2),ISNULL(PymntB4CO.Payment_Amount_B4CutOff,0)) AS Payment_Amount_B4CutOff
, GBankAllocInfAllocID AS [Entry#]
, (CONVERT(Decimal(18,2),ISNULL(GBAlloc.GBankAllocInfAmount,0))+ISNULL(CONVERT(Decimal(18,2),CTE_AP_Tax.[Tax1 Amount]),0))-CONVERT(Decimal(18,2),ISNULL(PymntB4CO.Payment_Amount_B4CutOff,0)) AS [Total Outstanding]
--, GBAlloc.GBankAllocInfAllocID as [Hard Cost Identifier]
, EXPNSE.[Expense-Key] as [Hard Cost Identifier1]
, EXPNSE.[Matter File#] as [Matter File#]
, EXPNSE.[Matter ID] AS [Matter-Key]
, EXPNSE.[Client Name] as [ClientInfoSortName]
, EXPNSE.[Matter Name] as [Matter Name]
, EXPNSE.[Matter Status] as [Matter Status]
, EXPNSE.[Timekeeper-Name] as [Timekeeper-Name]
, EXPNSE.[Billing-Type] as [Billing-Type]
, EXPNSE.[Date] as [Expense Date]
, EXPNSE.Quantity as [Quantity]
, EXPNSE.Price as [Price]
, EXPNSE.Amount as [Expense Amount]
, EXPNSE.[Tax1-Rate] as [Tax1-Rate]
, 0 as [Tax2-Rate]
, EXPNSE.[ExpenseCode] as [ExpenseCode]
, EXPNSE.[Expense-Name] as [Expense-Name]
, EXPNSE.[Description] as [Description]
, EXPNSE.[Notes] AS [Notes]
, EXPNSE.[Taxable/Non-Taxable] AS [Taxable/Non-Taxable]

FROM CTE_All_AP_Invs AS AAPInvs
LEFT OUTER JOIN CTE_AP_Pymnt_B4Cutoff AS PymntB4CO ON AAPInvs.[Accounts Payable Identifier] = PymntB4CO.[Accounts Payable Identifier]
LEFT OUTER JOIN GBAlloc ON GBAlloc.GBankAllocInfCheckID = AAPInvs.[Accounts Payable Identifier]
LEFT OUTER JOIN CTE_AP_Tax ON CTE_AP_Tax.GBankAllocInfCheckID=AAPInvs.[Accounts Payable Identifier] AND CTE_AP_Tax.GBankAllocInfAmount=GBAlloc.GBankAllocInfAmount
LEFT OUTER JOIN GLAcct ON GLAcct.GLAcctID = GBAlloc.GBankAllocInfGLID
LEFT OUTER JOIN APVendLi ON APVendLi.APVendorListID = AAPInvs.APInvoiceVendorID
LEFT OUTER JOIN [02_Matter] AS Matter ON Matter.MatterID = GBAlloc.MatterID
LEFT OUTER JOIN [dbo].[16_All_EXP_verify] AS EXPNSE ON EXPNSE.[Expense-Key]=GBankAllocInfAllocID
--LEFT OUTER JOIN dbo.TranIDX ON dbo.TranIDX.TranIndexSequenceID = dbo.GBAlloc.GBankAllocInfAllocID
--LEFT OUTER JOIN dbo.ActCode ON dbo.GBAlloc.GBankAllocInfActivityID = dbo.ActCode.ActivityCodesID
WHERE AAPInvs.[Total Bill Amount] - ISNULL(PymntB4CO.Payment_Amount_B4CutOff,0) <> CONVERT(Decimal(18,2),0)
AND GBAlloc.GBankAllocInfStatus=0
AND CONVERT(Decimal(18,2),ISNULL(GBAlloc.GBankAllocInfAmount,0)) <> CONVERT(Decimal(18,2),AAPInvs.[Tax1 Amount])

)

SELECT * FROM CTE_AP_Out_Invs 


GO


IF object_ID(N'[dbo].[0012_tabs_Fee]') IS NOT NULL 
           DROP VIEW [dbo].[0012_tabs_Fee]
GO

-- 0012_tabs_Fee
CREATE   VIEW dbo.[0012_tabs_Fee] AS
SELECT * FROM dbo.vw_Adapter_Fee;

GO


IF object_ID(N'[dbo].[16_1_SoftCost_EXP]') IS NOT NULL 
           DROP VIEW [dbo].[16_1_SoftCost_EXP]
GO

CREATE       VIEW [dbo].[16_1_SoftCost_EXP]
AS
--Records not covered in Hard cost view
WITH CTE AS(
SELECT  GBankAllocInfAmount,GBankAllocInfCheckID
FROM dbo.GBComm RIGHT OUTER JOIN
 dbo.GBAlloc   ON dbo.GBComm.GBankCommInfID = dbo.GBAlloc.GBankAllocInfCheckID
  left outer join
 dbo.GLAcct on dbo.GBAlloc.GBankAllocInfGLID=dbo.GLAcct.GLAcctID
 WHERE (dbo.GBAlloc.GBankAllocInfStatus = 0)
AND (CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650)
 THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END <> 0)
AND (dbo.GBAlloc.GBankAllocInfInvID = 0)
and (dbo.GBAlloc.GBankAllocInfEntryType <> 1600)
and dbo.GLAcct.glaccountnickname ='2400'
) 
 , CTE_AMT AS( SELECT  dbo.GBAlloc.GBankAllocInfAmount,GBankAllocInfCheckID,dbo.GBAlloc.GBankAllocInfAllocID
FROM dbo.GBComm RIGHT OUTER JOIN
 dbo.GBAlloc   ON dbo.GBComm.GBankCommInfID = dbo.GBAlloc.GBankAllocInfCheckID
  left outer join
 dbo.GLAcct on dbo.GBAlloc.GBankAllocInfGLID=dbo.GLAcct.GLAcctID
 WHERE (dbo.GBAlloc.GBankAllocInfStatus = 0)
AND (CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) 
 THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END <> 0)
AND (dbo.GBAlloc.GBankAllocInfInvID = 0)
and (dbo.GBAlloc.GBankAllocInfEntryType <> 1600)
and MatterID<>'0'
), CTE_MatterTotal AS(
 select sum(CONVERT(DECIMAL(18,2),CASE WHEN 
 (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END)) total
 ,matterid
 from GBAlloc
where (dbo.GBAlloc.GBankAllocInfStatus = 0)
and (dbo.GBAlloc.GBankAllocInfHoldFlag = 0)
AND (CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END <> 0)
AND (dbo.GBAlloc.GBankAllocInfInvID = 0)
group by matterid
having sum(CONVERT(DECIMAL(18,2),CASE WHEN 
 (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END))<>0
 )
SELECT 
dbo.GBAlloc.GBankAllocInfAllocID AS [Expense-Key]
, LTRIM(RTRIM(dbo.MattInf.MatterInfoMatterNum)) AS [Matter File#]
, LTRIM(RTRIM(dbo.ClntInf.ClientInfoSortName)) AS [Client Name]
, ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoFileDesc)), N'') AS [Matter Name]
, dbo.MattInf.MatterInfoStatus AS [Matter Status]
, LTRIM(RTRIM(dbo.LawInf.LawInfLawyerName)) AS [Timekeeper-Name]
, 'Billable' AS [Billing-Type]
, case when dbo.TranIDX.TranIndexDate<>0 then CONVERT(char(10), CONVERT(datetime, CONVERT(char(8), dbo.TranIDX.TranIndexDate)), 110) else '' end AS [Date]
, CONVERT(DECIMAL(18,2),CASE WHEN (GBankAllocInfQuantity = 0) THEN 1 ELSE GBankAllocInfQuantity END) AS Quantity
, CONVERT(DECIMAL(18,2),CASE WHEN (GBankAllocInfRate = 0) THEN GBankAllocInfAmount ELSE GBankAllocInfRate END) AS Price
--, dbo.MattInf.MatterInfoGSTDisbs as [Tax1-Rate]
,(CASE WHEN GBAlloc.GBankAllocInfGSTCat IN (78,110) THEN 0 ELSE dbo.MattInf.MatterInfoGSTDisbs END) as [Tax1-Rate]
--, dbo.MattInf.MatterInfoSalesTaxDisbs AS [Tax2-Rate]
,(CASE WHEN GBAlloc.GBankAllocInfGSTCat IN (78,110) THEN 0 ELSE dbo.MattInf.MatterInfoSalesTaxDisbs END) as [Tax2-Rate]
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesNickname)), N'') as [ExpenseCode]
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesName)), N'') AS [Expense-Name]
,LTRIM(RTRIM((CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(GBAlloc.GBankAllocInfExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),GBAlloc.GBankAllocInfExplanation)) ELSE ISNULL(GBAlloc.GBankAllocInfExplanation, ActCode.ActivityCodesName) END))) AS [Description]
, CASE WHEN (GBankAllocInfEntryType = 1600) 
 THEN '' ELSE 'Migrated Hard Cost' END AS [Notes]
, CONVERT(DECIMAL(18,2),CASE WHEN (dbo.GBAlloc.GBankAllocInfHoldFlag = 0) AND 
 (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) 
 THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END) AS Amount
 ,ISNULL(LTRIM(RTRIM(dbo.GBComm.GBankCommInfPaidTo)), '') AS [Paid To]
 ,LTRIM(RTRIM(dbo.GLAcct.GLAccountNickName)) as GLNickName
,LTRIM(RTRIM(dbo.GLAcct.GLAccountAcctName)) as GLName
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesName)), N'') AS Expense_Code_Name
, CASE WHEN (GBankAllocInfEntryType = 1600)  THEN 'Soft' ELSE 'Hard' END AS [Hard/Soft]
, dbo.MattInf.MatterInfoGSTDisbs 
, dbo.MattInf.MatterInfoSalesTaxDisbs 
, dbo.MattInf.MatterID AS [Matter ID]
, (CASE WHEN GBAlloc.GBankAllocInfGSTCat IN (78,110) THEN 'Non-Taxable' ELSE 'Taxable' END) AS [Taxable/Non-Taxable]
FROM dbo.GBComm RIGHT OUTER JOIN
 dbo.TranIDX INNER JOIN
 dbo.GBAlloc ON dbo.TranIDX.TranIndexSequenceID = dbo.GBAlloc.GBankAllocInfAllocID INNER JOIN
 dbo.LawInf INNER JOIN
 dbo.MattInf LEFT OUTER JOIN
 dbo.ClntInf ON dbo.MattInf.ClientInfoClientID = dbo.ClntInf.ClientInfoClientID ON dbo.LawInf.LawyerID = dbo.MattInf.MatterInfoRespLwyr ON dbo.TranIDX.MatterID = dbo.MattInf.MatterID ON
 dbo.GBComm.GBankCommInfID = dbo.GBAlloc.GBankAllocInfCheckID LEFT OUTER JOIN
 dbo.ActCode ON dbo.GBAlloc.GBankAllocInfActivityID = dbo.ActCode.ActivityCodesID left outer join
 dbo.GLAcct on dbo.GBAlloc.GBankAllocInfGLID=dbo.GLAcct.GLAcctID
 left outer join [dbo].[GBAcctI] on [dbo].[GBAcctI].GBankAcctInfBankAccountID=dbo.GBComm.GBankCommInfAccountID
 LEFT OUTER JOIN APInv ON APInv.APInvoiceID = GBAlloc.GBankAllocInfCheckID
 LEFT OUTER JOIN APVendLi ON APInv.APInvoiceVendorID = APVendLi.APVendorListID
 WHERE (dbo.GBAlloc.GBankAllocInfStatus = 0)
 and (dbo.GBAlloc.GBankAllocInfHoldFlag = 0)
AND (CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END <> 0)
AND (dbo.GBAlloc.GBankAllocInfInvID = 0)
--AND (dbo.MattInf.MatterInfoStatus = 0)
AND (dbo.MattInf.MatterInfoStatus <>2)
and (dbo.GBAlloc.GBankAllocInfEntryType <> 1600)
and dbo.GBAlloc.GBankAllocInfAllocID not in (select distinct [Entry#] from [18_AP_Invoices])
and (isnull(LTRIM(RTRIM([dbo].[GBAcctI].GBankAcctInfNickName)),'')='' and dbo.GBAlloc.GBankAllocInfAllocID not in (select distinct [Entry#] from [18_AP_Invoices]))
and exists (select MatterID from CTE_MatterTotal where CTE_MatterTotal.MatterID=dbo.MattInf.MatterID)

UNION ALL
--Negative Hard cost
SELECT 
dbo.GBAlloc.GBankAllocInfAllocID AS [Expense-Key]
, LTRIM(RTRIM(dbo.MattInf.MatterInfoMatterNum)) AS [Matter File#]
, LTRIM(RTRIM(dbo.ClntInf.ClientInfoSortName)) AS [Client Name]
, ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoFileDesc)), N'') AS [Matter Name]
, dbo.MattInf.MatterInfoStatus AS [Matter Status]
, LTRIM(RTRIM(dbo.LawInf.LawInfLawyerName)) AS [Timekeeper-Name]
, 'Billable' AS [Billing-Type]
, case when dbo.TranIDX.TranIndexDate<>0 then CONVERT(char(10), CONVERT(datetime, CONVERT(char(8), dbo.TranIDX.TranIndexDate)), 110) else '' end AS [Date]
, CONVERT(DECIMAL(18,2),CASE WHEN (GBankAllocInfQuantity = 0) THEN 1 ELSE GBankAllocInfQuantity END) AS Quantity
, CONVERT(DECIMAL(18,2),CASE WHEN (GBankAllocInfRate = 0) THEN GBankAllocInfAmount ELSE GBankAllocInfRate END) AS Price
--, dbo.MattInf.MatterInfoGSTDisbs as [Tax1-Rate]
,(CASE WHEN GBAlloc.GBankAllocInfGSTCat IN (78,110) THEN 0 ELSE dbo.MattInf.MatterInfoGSTDisbs END) as [Tax1-Rate]
--, dbo.MattInf.MatterInfoSalesTaxDisbs AS [Tax2-Rate]
,(CASE WHEN GBAlloc.GBankAllocInfGSTCat IN (78,110) THEN 0 ELSE dbo.MattInf.MatterInfoSalesTaxDisbs END) as [Tax2-Rate]
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesNickname)), N'') as [ExpenseCode]
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesName)), N'') AS [Expense-Name]
,LTRIM(RTRIM((CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(GBAlloc.GBankAllocInfExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),GBAlloc.GBankAllocInfExplanation)) ELSE ISNULL(GBAlloc.GBankAllocInfExplanation, ActCode.ActivityCodesName) END))) AS [Description]
, CASE WHEN (GBankAllocInfEntryType = 1600) 
 THEN '' ELSE 'Migrated Hard Cost' END AS [Notes]
, CONVERT(DECIMAL(18,2),CASE WHEN (dbo.GBAlloc.GBankAllocInfHoldFlag = 0) AND 
 (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) 
 THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END) AS Amount
 ,ISNULL(LTRIM(RTRIM(dbo.GBComm.GBankCommInfPaidTo)), '') AS [Paid To]
 ,LTRIM(RTRIM(dbo.GLAcct.GLAccountNickName)) as GLNickName
,LTRIM(RTRIM(dbo.GLAcct.GLAccountAcctName)) as GLName
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesName)), N'') AS Expense_Code_Name
, CASE WHEN (GBankAllocInfEntryType = 1600)  THEN 'Soft' ELSE 'Hard' END AS [Hard/Soft]
, dbo.MattInf.MatterInfoGSTDisbs 
, dbo.MattInf.MatterInfoSalesTaxDisbs 
, dbo.MattInf.MatterID AS [Matter ID]
, (CASE WHEN GBAlloc.GBankAllocInfGSTCat IN (78,110) THEN 'Non-Taxable' ELSE 'Taxable' END) AS [Taxable/Non-Taxable]
FROM dbo.GBComm RIGHT OUTER JOIN
 dbo.TranIDX INNER JOIN
 dbo.GBAlloc ON dbo.TranIDX.TranIndexSequenceID = dbo.GBAlloc.GBankAllocInfAllocID INNER JOIN
 dbo.LawInf INNER JOIN
 dbo.MattInf LEFT OUTER JOIN
dbo.ClntInf ON dbo.MattInf.ClientInfoClientID = dbo.ClntInf.ClientInfoClientID ON dbo.LawInf.LawyerID = dbo.MattInf.MatterInfoRespLwyr ON dbo.TranIDX.MatterID = dbo.MattInf.MatterID ON
 dbo.GBComm.GBankCommInfID = dbo.GBAlloc.GBankAllocInfCheckID LEFT OUTER JOIN
 dbo.ActCode ON dbo.GBAlloc.GBankAllocInfActivityID = dbo.ActCode.ActivityCodesID left outer join
 dbo.GLAcct on dbo.GBAlloc.GBankAllocInfGLID=dbo.GLAcct.GLAcctID
 left outer join [dbo].[GBAcctI] on [dbo].[GBAcctI].GBankAcctInfBankAccountID=dbo.GBComm.GBankCommInfAccountID
 LEFT OUTER JOIN APInv ON APInv.APInvoiceID = GBAlloc.GBankAllocInfCheckID
 LEFT OUTER JOIN APVendLi ON APInv.APInvoiceVendorID = APVendLi.APVendorListID
 --left outer join CTE_MatterTotal on CTE_MatterTotal.MatterID=dbo.MattInf.MatterID
 WHERE (dbo.GBAlloc.GBankAllocInfStatus = 0)
 and (dbo.GBAlloc.GBankAllocInfHoldFlag = 0)
AND (CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END <> 0)
AND (dbo.GBAlloc.GBankAllocInfInvID = 0)
--AND (dbo.MattInf.MatterInfoStatus = 0)
AND (dbo.MattInf.MatterInfoStatus <>2)
and (dbo.GBAlloc.GBankAllocInfEntryType <> 1600)
and dbo.GBAlloc.GBankAllocInfAllocID not in (select distinct [entry#] from [18_AP_Invoices])
and (isnull(LTRIM(RTRIM([dbo].[GBAcctI].GBankAcctInfNickName)),'')<>'' and dbo.GBAlloc.GBankAllocInfAllocID not in (select distinct [entry#] from [18_AP_Invoices]))
and exists (select MatterID from CTE_MatterTotal where CTE_MatterTotal.MatterID=dbo.MattInf.MatterID)
--and (isnull(LTRIM(RTRIM([dbo].[GBAcctI].GBankAcctInfNickName)),'')<>''and ISNULL(APInv.APInvoiceInvNumr,'') <> '')
and CONVERT(DECIMAL(18,2),CASE WHEN 
 (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END)<0

UNION ALL

--Soft Cost Expense
SELECT 
dbo.GBAlloc.GBankAllocInfAllocID AS [Expense-Key]
, LTRIM(RTRIM(dbo.MattInf.MatterInfoMatterNum)) AS [Matter File#]
, LTRIM(RTRIM(dbo.ClntInf.ClientInfoSortName)) AS [Client Name]
, ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoFileDesc)), N'') AS [Matter Name]
, dbo.MattInf.MatterInfoStatus AS [Matter Status]
, LTRIM(RTRIM(dbo.LawInf.LawInfLawyerName)) AS [Timekeeper-Name]
, 'Billable' AS [Billing-Type]
, case when dbo.TranIDX.TranIndexDate<>0 then CONVERT(char(10), CONVERT(datetime, CONVERT(char(8), dbo.TranIDX.TranIndexDate)), 110) else '' end AS [Date]
, CONVERT(DECIMAL(18,2),CASE WHEN (GBankAllocInfQuantity = 0) THEN 1 ELSE GBankAllocInfQuantity END) AS Quantity
, CONVERT(DECIMAL(18,2),CASE WHEN (GBankAllocInfRate = 0) THEN GBankAllocInfAmount ELSE GBankAllocInfRate END) AS Price
--, dbo.MattInf.MatterInfoGSTDisbs as [Tax1-Rate]
,(CASE WHEN GBAlloc.GBankAllocInfGSTCat IN (78,110) THEN 0 ELSE dbo.MattInf.MatterInfoGSTDisbs END) as [Tax1-Rate]
--, dbo.MattInf.MatterInfoSalesTaxDisbs AS [Tax2-Rate]
,(CASE WHEN GBAlloc.GBankAllocInfGSTCat IN (78,110) THEN 0 ELSE dbo.MattInf.MatterInfoSalesTaxDisbs END) as [Tax2-Rate]
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesNickname)), N'') as [ExpenseCode]
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesName)), N'') AS [Expense-Name]
,LTRIM(RTRIM((CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(GBAlloc.GBankAllocInfExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),GBAlloc.GBankAllocInfExplanation)) ELSE ISNULL(GBAlloc.GBankAllocInfExplanation, ActCode.ActivityCodesName) END))) AS [Description]
, CASE WHEN (GBankAllocInfEntryType = 1600) 
 THEN '' ELSE 'Migrated Hard Cost' END AS [Notes]
, CONVERT(DECIMAL(18,2),CASE WHEN (dbo.GBAlloc.GBankAllocInfHoldFlag = 0) AND 
 (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) 
 THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END) AS Amount
 ,ISNULL(LTRIM(RTRIM(dbo.GBComm.GBankCommInfPaidTo)), '') AS [Paid To]
 ,LTRIM(RTRIM(dbo.GLAcct.GLAccountNickName)) as GLNickName
,LTRIM(RTRIM(dbo.GLAcct.GLAccountAcctName)) as GLName
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesName)), N'') AS Expense_Code_Name
, CASE WHEN (GBankAllocInfEntryType = 1600)  THEN 'Soft' ELSE 'Hard' END AS [Hard/Soft]
, dbo.MattInf.MatterInfoGSTDisbs 
, dbo.MattInf.MatterInfoSalesTaxDisbs 
, dbo.MattInf.MatterID AS [Matter ID]
, (CASE WHEN GBAlloc.GBankAllocInfGSTCat IN (78,110) THEN 'Non-Taxable' ELSE 'Taxable' END) AS [Taxable/Non-Taxable]
FROM dbo.GBComm RIGHT OUTER JOIN
 dbo.TranIDX INNER JOIN
 dbo.GBAlloc ON dbo.TranIDX.TranIndexSequenceID = dbo.GBAlloc.GBankAllocInfAllocID LEFT OUTER JOIN
 dbo.LawInf LEFT OUTER JOIN
 dbo.MattInf LEFT OUTER JOIN
 dbo.ClntInf ON dbo.MattInf.ClientInfoClientID = dbo.ClntInf.ClientInfoClientID ON dbo.LawInf.LawyerID = dbo.MattInf.MatterInfoRespLwyr ON dbo.TranIDX.MatterID = dbo.MattInf.MatterID ON 
 dbo.GBComm.GBankCommInfID = dbo.GBAlloc.GBankAllocInfCheckID LEFT OUTER JOIN
 dbo.ActCode ON dbo.GBAlloc.GBankAllocInfActivityID = dbo.ActCode.ActivityCodesID
 --left outer join CTE_Explanation on dbo.GBAlloc.GBankAllocInfAllocID = CTE_Explanation.GBankAllocInfAllocID
 left outer join dbo.GLAcct on dbo.GBAlloc.GBankAllocInfGLID=dbo.GLAcct.GLAcctID
 left outer join [dbo].[GBAcctI] on [dbo].[GBAcctI].GBankAcctInfBankAccountID=dbo.GBComm.GBankCommInfAccountID
WHERE (dbo.GBAlloc.GBankAllocInfStatus = 0)
and (dbo.GBAlloc.GBankAllocInfHoldFlag = 0)
AND (CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) 
 --OR
 --(dbo.GBAlloc.GBankAllocInfEntryType = 2000) OR
 --(dbo.GBAlloc.GBankAllocInfEntryType = 2001) 
 THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END <> 0) 
AND (dbo.GBAlloc.GBankAllocInfInvID = 0) 
--AND (dbo.MattInf.MatterInfoStatus = 0)
AND (dbo.MattInf.MatterInfoStatus <>2)
and GBankAllocInfEntryType = 1600
and exists (select MatterID from CTE_MatterTotal where CTE_MatterTotal.MatterID=dbo.MattInf.MatterID)


GO


IF object_ID(N'[dbo].[0013_tabs_Cost]') IS NOT NULL 
           DROP VIEW [dbo].[0013_tabs_Cost]
GO

-- 0013_tabs_Cost
CREATE   VIEW dbo.[0013_tabs_Cost] AS
SELECT * FROM dbo.vw_Adapter_Cost;

GO


IF object_ID(N'[dbo].[16_2_HardCost_EXP]') IS NOT NULL 
           DROP VIEW [dbo].[16_2_HardCost_EXP]
GO


CREATE     VIEW [dbo].[16_2_HardCost_EXP]
AS

WITH CTE AS(
SELECT  GBankAllocInfAmount,GBankAllocInfCheckID
FROM dbo.GBComm RIGHT OUTER JOIN
 dbo.GBAlloc   ON dbo.GBComm.GBankCommInfID = dbo.GBAlloc.GBankAllocInfCheckID
  left outer join
 dbo.GLAcct on dbo.GBAlloc.GBankAllocInfGLID=dbo.GLAcct.GLAcctID
 WHERE (dbo.GBAlloc.GBankAllocInfStatus = 0)
AND (CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650)
 THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END <> 0)
AND (dbo.GBAlloc.GBankAllocInfInvID = 0)
and (dbo.GBAlloc.GBankAllocInfEntryType <> 1600)
and dbo.GLAcct.glaccountnickname ='2400'
) 
 , CTE_AMT AS( SELECT  dbo.GBAlloc.GBankAllocInfAmount,GBankAllocInfCheckID,dbo.GBAlloc.GBankAllocInfAllocID
FROM dbo.GBComm RIGHT OUTER JOIN
 dbo.GBAlloc   ON dbo.GBComm.GBankCommInfID = dbo.GBAlloc.GBankAllocInfCheckID
  left outer join
 dbo.GLAcct on dbo.GBAlloc.GBankAllocInfGLID=dbo.GLAcct.GLAcctID
 WHERE (dbo.GBAlloc.GBankAllocInfStatus = 0)
AND (CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) 
 THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END <> 0)
AND (dbo.GBAlloc.GBankAllocInfInvID = 0)
and (dbo.GBAlloc.GBankAllocInfEntryType <> 1600)
and MatterID<>'0'
)
 , CTE_MatterTotal AS(
 select sum(CONVERT(DECIMAL(18,2),CASE WHEN 
 (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END)) total
 ,matterid
 from GBAlloc
where (dbo.GBAlloc.GBankAllocInfStatus = 0)
and (dbo.GBAlloc.GBankAllocInfHoldFlag = 0)
AND (CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END <> 0)
AND (dbo.GBAlloc.GBankAllocInfInvID = 0)
group by matterid
having sum(CONVERT(DECIMAL(18,2),CASE WHEN 
 (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END))<>0
 )
SELECT DISTINCT dbo.GBAlloc.GBankAllocInfAllocID AS [Hard Cost Identifier]
, LTRIM(RTRIM(dbo.MattInf.MatterInfoMatterNum)) AS [Matter File#]
, M.ClientInfoSortName AS [Client Name]
, ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoFileDesc)), N'') AS [Matter Name]
, dbo.MattInf.MatterInfoStatus AS [Matter Status]
, LTRIM(RTRIM(dbo.LawInf.LawInfLawyerName)) AS [Timekeeper-Name]
, 'Billable' AS [Billing-Type]
, case when dbo.TranIDX.TranIndexDate<>0 then CONVERT(char(10), CONVERT(datetime, CONVERT(char(8), dbo.TranIDX.TranIndexDate)), 110) else '' end AS [Expense Date]
, CONVERT(DECIMAL(18,2),CASE WHEN (dbo.GBAlloc.GBankAllocInfQuantity = 0) THEN 1 ELSE dbo.GBAlloc.GBankAllocInfQuantity END) AS Quantity
, CONVERT(DECIMAL(18,2),CASE WHEN (dbo.GBAlloc.GBankAllocInfRate = 0) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE dbo.GBAlloc.GBankAllocInfRate END) AS Price
,CONVERT(DECIMAL(18,2),CASE WHEN 
 (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END) AS [Expense Amount]
--, dbo.MattInf.MatterInfoGSTDisbs AS [Tax1-Rate]
,(CASE WHEN GBAlloc.GBankAllocInfGSTCat IN (78,110) THEN 0 ELSE dbo.MattInf.MatterInfoGSTDisbs END) AS [Tax1-Rate]
--, dbo.MattInf.MatterInfoSalesTaxDisbs AS [Tax2-Rate]
,(CASE WHEN GBAlloc.GBankAllocInfGSTCat IN (78,110) THEN 0 ELSE dbo.MattInf.MatterInfoSalesTaxDisbs END) AS [Tax2-Rate]
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesNickname)), N'') as [ExpenseCode]
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesName)), N'') AS [Expense-Name]
, LTRIM(RTRIM(CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(GBAlloc.GBankAllocInfExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),GBAlloc.GBankAllocInfExplanation)) ELSE ISNULL(GBAlloc.GBankAllocInfExplanation, ActCode.ActivityCodesName) END)) AS [Description]
, CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 1600)  THEN '' ELSE 'Migrated Hard Cost' END AS [Notes]
, dbo.gballoc.GBankAllocInfCheckID as [Bank Identifier]
, TranIDX.TranIndexDate AS [Payment Date]
, LTRIM(RTRIM([dbo].[GBAcctI].GBankAcctInfNickName)) AS [Bank COA #]
, LTRIM(RTRIM([dbo].[GBAcctI].GBankAcctInfBank)) AS [Bank Name]

--Columns to be added
--Firm Expense COA#	
, CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 1650) THEN ActCode.ActivityCodesName ELSE 0 END AS [Firm Expense COA#]

--Firm Expense COA Description
,CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 1650) THEN
  LTRIM(RTRIM((CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(GBAlloc.GBankAllocInfExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),GBAlloc.GBankAllocInfExplanation)) ELSE ISNULL(GBAlloc.GBankAllocInfExplanation, ActCode.ActivityCodesName) END))) ELSE '' END AS [Firm Expense COA Description]
--Firm Expense Description
, CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 1650) THEN GBAlloc.GBankAllocInfExplanation ELSE '' END AS [Firm Expense Description]
, '' AS [Transaction Type]
, (CASE dbo.GBComm.GBankCommInfCashOrCheck WHEN 0 THEN 'None' 
  WHEN 1 THEN 'Cheque' WHEN 2 THEN 'Cash' WHEN 3 THEN 'Credit Card'
  WHEN 4 THEN 'Other' WHEN 5 THEN 'Bank Cheque' WHEN 6 THEN 'Direct Deposit'
  WHEN 7 THEN 'Money Order' WHEN 8 THEN 'Wire' WHEN 9 THEN 'Certified Cheque'
  WHEN 11 THEN 'e-Transfer' WHEN 12 THEN 'Debit'
 WHEN 13 THEN 'ACH/eCheque' WHEN 14 THEN 'PayPal'
 END) AS [Transaction Method]
, LTRIM(RTRIM(GBComm.GBankCommInfCheck)) AS [Reference #]
, LTRIM(RTRIM(GBComm.GBankCommInfPaidTo)) AS [Payee]
, LTRIM(RTRIM(CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(GBAlloc.GBankAllocInfExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),GBAlloc.GBankAllocInfExplanation)) ELSE ISNULL(GBAlloc.GBankAllocInfExplanation, ActCode.ActivityCodesName) END)) AS Memo

--Memo 2
,'' [Memo2]

, GBAlloc.GBankAllocInfAmount AS [Payment Amount]
,CONVERT(DECIMAL(18,2),(SELECT (SELECT SUM(GBankAllocInfAmount) FROM CTE  WHERE CTE.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID)*((SELECT CONVERT(DECIMAL(18,2),(CTE_AMT.GBankAllocInfAmount*100)/(SELECT (CASE WHEN SUM(ISNULL(GBankAllocInfAmount,0))=0 THEN 1 ELSE SUM(ISNULL(GBankAllocInfAmount,0)) END) FROM CTE_AMT  WHERE CTE_AMT.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID)) FROM CTE_AMT  WHERE CTE_AMT.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID AND CTE_AMT.GBankAllocInfAllocID=dbo.GBAlloc.GBankAllocInfAllocID )/100) FROM CTE_AMT  WHERE CTE_AMT.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID AND CTE_AMT.GBankAllocInfAllocID=dbo.GBAlloc.GBankAllocInfAllocID)) AS [Tax1 Amount]
, 0 AS [Tax2 Amount]
,CONVERT(DECIMAL(18,2), CONVERT(DECIMAL(18,2),CASE WHEN 
(dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
(dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
(dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
(dbo.GBAlloc.GBankAllocInfEntryType = 1650) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END) + isnull((SELECT (SELECT SUM(GBankAllocInfAmount) FROM CTE  WHERE CTE.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID)*((SELECT CONVERT(DECIMAL(18,2),(CTE_AMT.GBankAllocInfAmount*100)/(SELECT (CASE WHEN SUM(ISNULL(GBankAllocInfAmount,0))=0 THEN 1 ELSE SUM(ISNULL(GBankAllocInfAmount,0)) END) FROM CTE_AMT  WHERE CTE_AMT.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID)) FROM CTE_AMT  WHERE CTE_AMT.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID AND CTE_AMT.GBankAllocInfAllocID=dbo.GBAlloc.GBankAllocInfAllocID )/100) FROM CTE_AMT  WHERE CTE_AMT.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID AND CTE_AMT.GBankAllocInfAllocID=dbo.GBAlloc.GBankAllocInfAllocID),0)) AS [Total Paid]

--Created Date 

,(SELECT CONVERT(DECIMAL(18,2),(CTE_AMT.GBankAllocInfAmount*100)/(SELECT (CASE WHEN SUM(ISNULL(GBankAllocInfAmount,0))=0 THEN 1 ELSE SUM(ISNULL(GBankAllocInfAmount,0)) END) FROM CTE_AMT  WHERE CTE_AMT.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID)) FROM CTE_AMT  WHERE CTE_AMT.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID AND CTE_AMT.GBankAllocInfAllocID=dbo.GBAlloc.GBankAllocInfAllocID ) AS GSTPercentage
, dbo.GBAlloc.GBankAllocInfGSTCat
, ISNULL(LTRIM(RTRIM(dbo.GBComm.GBankCommInfPaidTo)), '') AS [Paid To ORG]
, CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 1600)  THEN 'Soft' ELSE 'Hard' END AS [Hard/Soft]
, dbo.GBAlloc.GBankAllocInfEntryType
, dbo.GBAlloc.GBankAllocInfInvID
, dbo.MattInf.MatterInfoStatus AS Status 
, dbo.GBAlloc.GBankAllocInfHoldFlag
, dbo.MattInf.MatterInfoCreditHold
, dbo.GBAlloc.GBankAllocInfTaxStatus
, APInv.APInvoiceInvNumr
, LTRIM(RTRIM(APVendLi.APVendorListSortName)) AS APVendorListSortName
, LTRIM(RTRIM(GLAcct.GLAccountNickName)) AS GLAccountAcctNumber
, LTRIM(RTRIM(ISNULL(APVendLi.APVendorListSortName, GLAcct.GLAccountAcctName))) AS GLAccountAcctName
, dbo.MattInf.MatterInfoGSTDisbs 
, dbo.MattInf.MatterInfoSalesTaxDisbs 
, dbo.MattInf.MatterID AS [Matter Identifier]
, LTRIM(RTRIM(dbo.MattInf.MatterInfoMatterNum)) AS MatterFileNumber
, (CASE WHEN GBAlloc.GBankAllocInfGSTCat IN (78,110) THEN 'Non-Taxable' ELSE 'Taxable' END) AS [Taxable/Non-Taxable]
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesName)), N'') AS Expense_Code_Name

FROM dbo.GBComm RIGHT OUTER JOIN
 dbo.TranIDX INNER JOIN
 dbo.GBAlloc ON dbo.TranIDX.TranIndexSequenceID = dbo.GBAlloc.GBankAllocInfAllocID INNER JOIN
 dbo.LawInf INNER JOIN
 dbo.MattInf ON dbo.LawInf.LawyerID = dbo.MattInf.MatterInfoRespLwyr ON dbo.TranIDX.MatterID = dbo.MattInf.MatterID ON
 dbo.GBComm.GBankCommInfID = dbo.GBAlloc.GBankAllocInfCheckID LEFT OUTER JOIN
 dbo.ActCode ON dbo.GBAlloc.GBankAllocInfActivityID = dbo.ActCode.ActivityCodesID left outer join
 dbo.GLAcct on dbo.GBAlloc.GBankAllocInfGLID=dbo.GLAcct.GLAcctID
 left outer join [dbo].[GBAcctI] on [dbo].[GBAcctI].GBankAcctInfBankAccountID=dbo.GBComm.GBankCommInfAccountID
 LEFT OUTER JOIN APInv ON APInv.APInvoiceID = GBAlloc.GBankAllocInfCheckID
 LEFT OUTER JOIN APVendLi ON APInv.APInvoiceVendorID = APVendLi.APVendorListID
 Left Outer join [02_Matter] as M on M.[Matter-Key (Do not change)] = MattInf.MatterID
 --left outer join CTE_MatterTotal on CTE_MatterTotal.MatterID=dbo.MattInf.MatterID
 WHERE (dbo.GBAlloc.GBankAllocInfStatus = 0)
and (dbo.GBAlloc.GBankAllocInfHoldFlag = 0)
AND (CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END <> 0)
AND (dbo.GBAlloc.GBankAllocInfInvID = 0)
--AND (dbo.MattInf.MatterInfoStatus = 0)
AND (dbo.MattInf.MatterInfoStatus <>2)
and (dbo.GBAlloc.GBankAllocInfEntryType <> 1600)
and dbo.GBAlloc.GBankAllocInfAllocID not in (select distinct [entry#] from [18_AP_Invoices])
and (isnull(LTRIM(RTRIM([dbo].[GBAcctI].GBankAcctInfNickName)),'')<>'' and dbo.GBAlloc.GBankAllocInfAllocID not in (select distinct [entry#] from [18_AP_Invoices]))
and exists (select MatterID from CTE_MatterTotal where CTE_MatterTotal.MatterID=dbo.MattInf.MatterID)
--and (isnull(LTRIM(RTRIM([dbo].[GBAcctI].GBankAcctInfNickName)),'')<>''and ISNULL(APInv.APInvoiceInvNumr,'') <> '')
and CONVERT(DECIMAL(18,2),CASE WHEN 
 (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END)>0

GO


IF object_ID(N'[dbo].[0014_tabs_Payment]') IS NOT NULL 
           DROP VIEW [dbo].[0014_tabs_Payment]
GO

-- 0014_tabs_Payment
CREATE   VIEW dbo.[0014_tabs_Payment] AS
SELECT * FROM dbo.vw_Adapter_Payment;

GO


IF object_ID(N'[dbo].[16_3_All_HardCost_Verify]') IS NOT NULL 
           DROP VIEW [dbo].[16_3_All_HardCost_Verify]
GO

CREATE   VIEW [dbo].[16_3_All_HardCost_Verify]
AS

WITH CTE AS(
SELECT  GBankAllocInfAmount,GBankAllocInfCheckID
FROM dbo.GBComm RIGHT OUTER JOIN
 dbo.GBAlloc   ON dbo.GBComm.GBankCommInfID = dbo.GBAlloc.GBankAllocInfCheckID
  left outer join
 dbo.GLAcct on dbo.GBAlloc.GBankAllocInfGLID=dbo.GLAcct.GLAcctID
 WHERE (dbo.GBAlloc.GBankAllocInfStatus = 0)
AND (CASE WHEN (dbo.GBAlloc.GBankAllocInfHoldFlag = 0) AND ((dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650))
 THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END <> 0)
AND (dbo.GBAlloc.GBankAllocInfInvID = 0)
and (dbo.GBAlloc.GBankAllocInfEntryType <> 1600)
and dbo.GLAcct.glaccountnickname ='2400'
) 
 , CTE_AMT AS( SELECT  dbo.GBAlloc.GBankAllocInfAmount,GBankAllocInfCheckID,dbo.GBAlloc.GBankAllocInfAllocID
FROM dbo.GBComm RIGHT OUTER JOIN
 dbo.GBAlloc   ON dbo.GBComm.GBankCommInfID = dbo.GBAlloc.GBankAllocInfCheckID
  left outer join
 dbo.GLAcct on dbo.GBAlloc.GBankAllocInfGLID=dbo.GLAcct.GLAcctID
 WHERE (dbo.GBAlloc.GBankAllocInfStatus = 0)
AND (CASE WHEN (dbo.GBAlloc.GBankAllocInfHoldFlag = 0) AND ((dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650)) 
 THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END <> 0)
AND (dbo.GBAlloc.GBankAllocInfInvID = 0)
and (dbo.GBAlloc.GBankAllocInfEntryType <> 1600)
and MatterID<>'0'
)
SELECT DISTINCT dbo.GBAlloc.GBankAllocInfAllocID AS [Hard Cost Identifier]
--, LTRIM(RTRIM(dbo.MattInf.MatterInfoMatterNum)) AS [Matter File#]
,LTRIM(RTRIM(CASE WHEN (dbo.MATTINF.MatterInfoStatus = 0) THEN dbo.MATTINF.MatterInfoMatterNum ELSE SUBSTRING(dbo.MATTINF.MatterInfoMatterNum, 3, 15) END)) AS [Matter File#]
, '' as [Client Name]
, ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoFileDesc)), N'') AS [Matter Name]
, dbo.MattInf.MatterInfoStatus as [Matter Status]
, LTRIM(RTRIM(dbo.LawInf.LawInfLawyerName)) AS [Timekeeper-Name]
, 'Billable' AS [Billing-Type]
, case when dbo.TranIDX.TranIndexDate<>0 then CONVERT(char(10), CONVERT(datetime, CONVERT(char(8), dbo.TranIDX.TranIndexDate)), 110) else '' end AS [Expense Date]
, CONVERT(DECIMAL(18,2),CASE WHEN (dbo.GBAlloc.GBankAllocInfQuantity = 0) THEN 1 ELSE dbo.GBAlloc.GBankAllocInfQuantity END) AS Quantity
, CONVERT(DECIMAL(18,2),CASE WHEN (dbo.GBAlloc.GBankAllocInfRate = 0) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE dbo.GBAlloc.GBankAllocInfRate END) AS Price
,CONVERT(DECIMAL(18,2),CASE WHEN (dbo.GBAlloc.GBankAllocInfHoldFlag = 0) AND 
 ((dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650)) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END) AS [Expense Amount]
,(CASE WHEN GBAlloc.GBankAllocInfGSTCat IN (78,110) THEN 0 ELSE dbo.MattInf.MatterInfoGSTDisbs END) AS [Tax1-Rate]
--, dbo.MattInf.MatterInfoGSTDisbs AS [Tax1-Rate]
,(CASE WHEN GBAlloc.GBankAllocInfGSTCat IN (78,110) THEN 0 ELSE dbo.MattInf.MatterInfoSalesTaxDisbs END) AS [Tax2-Rate]
--, dbo.MattInf.MatterInfoSalesTaxDisbs AS [Tax2-Rate]
, '' AS [ExpenseCode]
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesName)), N'') AS [Expense-Name]
, LTRIM(RTRIM(CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(GBAlloc.GBankAllocInfExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),GBAlloc.GBankAllocInfExplanation)) ELSE ISNULL(GBAlloc.GBankAllocInfExplanation, ActCode.ActivityCodesName) END)) AS [Description]
, CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 1600)  THEN '' ELSE 'Migrated Hard Cost' END AS [Notes]
, dbo.gballoc.GBankAllocInfCheckID as [Bank Identifier]
, TranIDX.TranIndexDate AS [Payment Date]
, LTRIM(RTRIM([dbo].[GBAcctI].GBankAcctInfNickName)) AS [Bank COA #]
, LTRIM(RTRIM([dbo].[GBAcctI].GBankAcctInfBank)) AS [Bank Name]
, '' as [Firm Expense COA#]
, '' as [Firm Expense COA Description]
, '' as [Firm Expense Description]
, '' AS [Transaction Type]
, (CASE dbo.GBComm.GBankCommInfCashOrCheck WHEN 0 THEN 'None' 
  WHEN 1 THEN 'Cheque' WHEN 2 THEN 'Cash' WHEN 3 THEN 'Credit Card'
  WHEN 4 THEN 'Other' WHEN 5 THEN 'Bank Cheque' WHEN 6 THEN 'Direct Deposit'
  WHEN 7 THEN 'Money Order' WHEN 8 THEN 'Wire' WHEN 9 THEN 'Certified Cheque'
  WHEN 11 THEN 'e-Transfer' WHEN 12 THEN 'Debit'
 WHEN 13 THEN 'ACH/eCheque' WHEN 14 THEN 'PayPal'
 END) AS [Transaction Method]
 , LTRIM(RTRIM(GBComm.GBankCommInfCheck)) AS [Reference #]
, LTRIM(RTRIM(GBComm.GBankCommInfPaidTo)) AS [Payee]
, LTRIM(RTRIM(CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(GBAlloc.GBankAllocInfExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),GBAlloc.GBankAllocInfExplanation)) ELSE ISNULL(GBAlloc.GBankAllocInfExplanation, ActCode.ActivityCodesName) END)) AS Memo
,'' as [Memo2]
, GBAlloc.GBankAllocInfAmount AS [Payment Amount]
,CONVERT(DECIMAL(18,2),(SELECT (SELECT SUM(GBankAllocInfAmount) FROM CTE  WHERE CTE.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID)*((SELECT CONVERT(DECIMAL(18,2),(CTE_AMT.GBankAllocInfAmount*100)/(SELECT (CASE WHEN SUM(ISNULL(GBankAllocInfAmount,0))=0 THEN 1 ELSE SUM(ISNULL(GBankAllocInfAmount,0)) END) FROM CTE_AMT  WHERE CTE_AMT.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID)) FROM CTE_AMT  WHERE CTE_AMT.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID AND CTE_AMT.GBankAllocInfAllocID=dbo.GBAlloc.GBankAllocInfAllocID )/100) FROM CTE_AMT  WHERE CTE_AMT.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID AND CTE_AMT.GBankAllocInfAllocID=dbo.GBAlloc.GBankAllocInfAllocID)) AS [Tax1 Amount]
, 0 AS [Tax2 Amount]
,CONVERT(DECIMAL(18,2), CONVERT(DECIMAL(18,2),CASE WHEN (dbo.GBAlloc.GBankAllocInfHoldFlag = 0) AND
((dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
(dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
(dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
(dbo.GBAlloc.GBankAllocInfEntryType = 1650)) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END) + isnull((SELECT (SELECT SUM(GBankAllocInfAmount) FROM CTE  WHERE CTE.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID)*((SELECT CONVERT(DECIMAL(18,2),(CTE_AMT.GBankAllocInfAmount*100)/(SELECT (CASE WHEN SUM(ISNULL(GBankAllocInfAmount,0))=0 THEN 1 ELSE SUM(ISNULL(GBankAllocInfAmount,0)) END) FROM CTE_AMT  WHERE CTE_AMT.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID)) FROM CTE_AMT  WHERE CTE_AMT.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID AND CTE_AMT.GBankAllocInfAllocID=dbo.GBAlloc.GBankAllocInfAllocID )/100) FROM CTE_AMT  WHERE CTE_AMT.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID AND CTE_AMT.GBankAllocInfAllocID=dbo.GBAlloc.GBankAllocInfAllocID),0)) AS [Total Paid]
,'' as [Cleared Date]
, dbo.MattInf.MatterID AS [Matter Identifier]
, dbo.MattInf.MatterID AS [Matter ID]
, (CASE WHEN GBAlloc.GBankAllocInfGSTCat IN (78,110) THEN 'Non-Taxable' ELSE 'Taxable' END) AS [Taxable/Non-Taxable]
,(SELECT CONVERT(DECIMAL(18,2),(CTE_AMT.GBankAllocInfAmount*100)/(SELECT (CASE WHEN SUM(ISNULL(GBankAllocInfAmount,0))=0 THEN 1 ELSE SUM(ISNULL(GBankAllocInfAmount,0)) END) FROM CTE_AMT  WHERE CTE_AMT.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID)) FROM CTE_AMT  WHERE CTE_AMT.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID AND CTE_AMT.GBankAllocInfAllocID=dbo.GBAlloc.GBankAllocInfAllocID ) AS GSTPercentage
, dbo.GBAlloc.GBankAllocInfGSTCat
, ISNULL(LTRIM(RTRIM(dbo.GBComm.GBankCommInfPaidTo)), '') AS [Paid To ORG]
, CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 1600)  THEN 'Soft' ELSE 'Hard' END AS [Hard/Soft]
, dbo.GBAlloc.GBankAllocInfEntryType
, dbo.GBAlloc.GBankAllocInfInvID
, dbo.GBAlloc.GBankAllocInfHoldFlag
, dbo.MattInf.MatterInfoCreditHold
, dbo.GBAlloc.GBankAllocInfTaxStatus
, APInv.APInvoiceInvNumr
, LTRIM(RTRIM(APVendLi.APVendorListSortName)) AS APVendorListSortName
, LTRIM(RTRIM(GLAcct.GLAccountNickName)) AS GLAccountAcctNumber
, LTRIM(RTRIM(ISNULL(APVendLi.APVendorListSortName, GLAcct.GLAccountAcctName))) AS GLAccountAcctName
, dbo.MattInf.MatterInfoGSTDisbs 
, dbo.MattInf.MatterInfoSalesTaxDisbs 
FROM dbo.GBComm RIGHT OUTER JOIN
 dbo.TranIDX INNER JOIN
 dbo.GBAlloc ON dbo.TranIDX.TranIndexSequenceID = dbo.GBAlloc.GBankAllocInfAllocID INNER JOIN
 dbo.LawInf INNER JOIN
 dbo.MattInf ON dbo.LawInf.LawyerID = dbo.MattInf.MatterInfoRespLwyr ON dbo.TranIDX.MatterID = dbo.MattInf.MatterID ON
 dbo.GBComm.GBankCommInfID = dbo.GBAlloc.GBankAllocInfCheckID LEFT OUTER JOIN
 dbo.ActCode ON dbo.GBAlloc.GBankAllocInfActivityID = dbo.ActCode.ActivityCodesID left outer join
 dbo.GLAcct on dbo.GBAlloc.GBankAllocInfGLID=dbo.GLAcct.GLAcctID
 left outer join [dbo].[GBAcctI] on [dbo].[GBAcctI].GBankAcctInfBankAccountID=dbo.GBComm.GBankCommInfAccountID
 LEFT OUTER JOIN APInv ON APInv.APInvoiceID = GBAlloc.GBankAllocInfCheckID
 LEFT OUTER JOIN APVendLi ON APInv.APInvoiceVendorID = APVendLi.APVendorListID
 WHERE (dbo.GBAlloc.GBankAllocInfStatus = 0)
AND (CASE WHEN (dbo.GBAlloc.GBankAllocInfHoldFlag = 0) AND ((dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650)) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END <> 0)
AND (dbo.GBAlloc.GBankAllocInfInvID = 0)
--AND (dbo.MattInf.MatterInfoStatus = 0)
AND (dbo.MattInf.MatterInfoStatus <>2)
and (dbo.GBAlloc.GBankAllocInfEntryType <> 1600)


GO


IF object_ID(N'[dbo].[0015_tabs_StatementGroup]') IS NOT NULL 
           DROP VIEW [dbo].[0015_tabs_StatementGroup]
GO

-- 0015_tabs_StatementGroup
CREATE   VIEW dbo.[0015_tabs_StatementGroup] AS
SELECT * FROM dbo.vw_Adapter_StatementGroup;

GO


IF object_ID(N'[dbo].[17_All_EXP_HoldFlag]') IS NOT NULL 
           DROP VIEW [dbo].[17_All_EXP_HoldFlag]
GO

CREATE   VIEW [dbo].[17_All_EXP_HoldFlag]
AS
SELECT dbo.GBAlloc.GBankAllocInfAllocID AS [Expense-Key]
, dbo.MattInf.MatterID AS [Matter-Key]
,LTRIM(RTRIM(CASE WHEN (dbo.MATTINF.MatterInfoStatus = 0) THEN dbo.MATTINF.MatterInfoMatterNum ELSE SUBSTRING(dbo.MATTINF.MatterInfoMatterNum, 3, 15) END)) AS [Matter File#]
, LTRIM(RTRIM(dbo.ClntInf.ClientInfoSortName)) AS [Client Name]
, ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoFileDesc)), N'') AS [Matter Name]
, dbo.MattInf.MatterInfoStatus AS [Matter Status]
, LTRIM(RTRIM(dbo.LawInf.LawInfLawyerName)) AS [Timekeeper-Name]
, 'Billable' AS [Billing-Type]
, case when dbo.TranIDX.TranIndexDate<>0 then CONVERT(char(10), CONVERT(datetime, CONVERT(char(8), dbo.TranIDX.TranIndexDate)), 110) else '' end AS [Date]
, CONVERT(DECIMAL(18,2),CASE WHEN (GBankAllocInfQuantity = 0) THEN 1 ELSE GBankAllocInfQuantity END) AS Quantity
, CONVERT(DECIMAL(18,2),CASE WHEN (GBankAllocInfRate = 0) THEN GBankAllocInfAmount ELSE GBankAllocInfRate END) AS Price
, dbo.MattInf.MatterInfoGSTDisbs as [Tax1-Rate]
, dbo.MattInf.MatterInfoSalesTaxDisbs AS [Tax2-Rate]
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesNickname)), N'') as [ExpenseCode]
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesName)), N'') AS [Expense-Name]
,LTRIM(RTRIM((CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(GBAlloc.GBankAllocInfExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),GBAlloc.GBankAllocInfExplanation)) ELSE ISNULL(GBAlloc.GBankAllocInfExplanation, ActCode.ActivityCodesName) END))) AS [Description]
,CASE WHEN (GBankAllocInfEntryType = 1600) THEN '' ELSE 'Migrated Hard Cost' END AS [Notes]
, CONVERT(DECIMAL(18,2),CASE WHEN --(dbo.GBAlloc.GBankAllocInfHoldFlag = 0) AND 
 (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) 
 THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END) AS Amount
 
, dbo.ClntInf.ClientInfoClientID, dbo.ClntInf.ClientInfoClientNum,  dbo.MattInf.MatterID AS [Matter ID]
, LTRIM(RTRIM(dbo.MattInf.MatterInfoMatterNum)) AS MatterFileNumberOrig
, dbo.GBAlloc.GBankAllocInfGSTCat, ISNULL(LTRIM(RTRIM(dbo.GBComm.GBankCommInfPaidTo)), '') AS [Paid To]
,LTRIM(RTRIM(dbo.GLAcct.GLAccountNickName)) as GLNickName,LTRIM(RTRIM(dbo.GLAcct.GLAccountAcctName)) as GLName
, CASE WHEN (GBankAllocInfEntryType = 1600) THEN 'Soft' ELSE 'Hard' END AS [Hard/Soft]
, dbo.GBAlloc.GBankAllocInfEntryType , dbo.GBAlloc.GBankAllocInfInvID, dbo.GBAlloc.GBankAllocInfHoldFlag, dbo.MattInf.MatterInfoCreditHold, 
 dbo.GBAlloc.GBankAllocInfTaxStatus
-- , (CASE WHEN isnull(activitycodesflags,'') IN (520,536,12,0,524) THEN 'Non-Taxable' ELSE 'Taxable' END ) AS [Taxable/Non-Taxable]
, (CASE WHEN GBAlloc.GBankAllocInfGSTCat IN (78,110) THEN 'Non-Taxable' ELSE 'Taxable' END) AS [Taxable/Non-Taxable]
FROM dbo.GBComm RIGHT OUTER JOIN
 dbo.TranIDX INNER JOIN
 dbo.GBAlloc ON dbo.TranIDX.TranIndexSequenceID = dbo.GBAlloc.GBankAllocInfAllocID LEFT OUTER JOIN
 dbo.LawInf LEFT OUTER JOIN
 dbo.MattInf LEFT OUTER JOIN
 dbo.ClntInf ON dbo.MattInf.ClientInfoClientID = dbo.ClntInf.ClientInfoClientID ON dbo.LawInf.LawyerID = dbo.MattInf.MatterInfoRespLwyr ON dbo.TranIDX.MatterID = dbo.MattInf.MatterID ON 
 dbo.GBComm.GBankCommInfID = dbo.GBAlloc.GBankAllocInfCheckID LEFT OUTER JOIN
 dbo.ActCode ON dbo.GBAlloc.GBankAllocInfActivityID = dbo.ActCode.ActivityCodesID
left outer join dbo.GLAcct on dbo.GBAlloc.GBankAllocInfGLID=dbo.GLAcct.GLAcctID
WHERE (dbo.GBAlloc.GBankAllocInfStatus = 0) 
AND (CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) 
 --OR (dbo.GBAlloc.GBankAllocInfEntryType = 2000) 
 --OR (dbo.GBAlloc.GBankAllocInfEntryType = 2001)  
 -- OR (dbo.GBAlloc.GBankAllocInfEntryType = 2015)
 THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END <> 0) 
AND (dbo.GBAlloc.GBankAllocInfInvID = 0) 
--AND (dbo.GBAlloc.GBankAllocInfHoldFlag = 0) 
--AND (dbo.MattInf.MatterInfoStatus = 0)
AND (dbo.MattInf.MatterInfoStatus <>2)

GO


IF object_ID(N'[dbo].[0016_tabs_AccountsPayable]') IS NOT NULL 
           DROP VIEW [dbo].[0016_tabs_AccountsPayable]
GO

-- 0016_tabs_AccountsPayable
CREATE   VIEW dbo.[0016_tabs_AccountsPayable] AS
SELECT * FROM dbo.vw_Adapter_AccountsPayable;

GO


IF object_ID(N'[dbo].[19_AP_Invoices_HoldFlag]') IS NOT NULL 
           DROP VIEW [dbo].[19_AP_Invoices_HoldFlag]
GO

CREATE   VIEW [dbo].[19_AP_Invoices_HoldFlag]
AS
WITH CTE_All_AP_Invs AS
(
SELECT DISTINCT 
  APInv.APInvoiceID AS [Accounts Payable Identifier], APInv.APInvoiceVendorID, APInv.APInvoiceEntryDate, APInv.APInvoiceDueDate, APInv.APInvoiceInvNumr, APInv.APInvoiceExpl
, CONVERT(Decimal(18,2),ISNULL(APInv.APInvoiceTotBasePST,0)) - CONVERT(Decimal(18,2),ISNULL(APInv.APInvoiceTotDisc,0)) AS [Bill Amount]
, CONVERT(Decimal(18,2),ISNULL(APInv.APInvoiceTotGST,0)) AS [Tax1 Amount]
, CONVERT(Decimal(18,2),ISNULL(APInv.APInvoiceTotBasePST,0)) - CONVERT(Decimal(18,2),ISNULL(APInv.APInvoiceTotDisc,0)) + CONVERT(Decimal(18,2),ISNULL(APInv.APInvoiceTotGST,0)) AS [Total Bill Amount]
FROM APInv 
WHERE 0=0
AND APInv.APInvoiceStatus=0
AND CONVERT(Decimal(18,2),ISNULL(APInv.APInvoiceTotBasePST,0)) + CONVERT(Decimal(18,2),ISNULL(APInv.APInvoiceTotGST,0)) - CONVERT(Decimal(18,2),ISNULL(APInv.APInvoiceTotDisc,0)) <> CONVERT(Decimal(18,2),0)
)
,CTE_AP_Tax AS
(
SELECT DISTINCT GBankAllocInfCheckID,GBankAllocInfAmount,[Tax1 Amount], GBankAllocInfAllocID
FROM( 
		select GBankAllocInfCheckID,GBankAllocInfAmount ,CTE_All_AP_Invs.[Tax1 Amount], MAX(GBAlloc.GBankAllocInfAllocID) AS GBankAllocInfAllocID
		, RANK() OVER (PARTITION BY GBankAllocInfCheckID ORDER BY GBankAllocInfAmount DESC) AS rk
		from GBAlloc 
		left outer join CTE_All_AP_Invs on CTE_All_AP_Invs.[Accounts Payable Identifier]=GBankAllocInfCheckID
		--WHERE GBankAllocInfCheckID=861861
		GROUP BY GBankAllocInfCheckID,GBankAllocInfAmount ,CTE_All_AP_Invs.[Tax1 Amount]
	
)t WHERE t.rk=1 --AND GBankAllocInfCheckID='4567'
)
, CTE_AP_Pymnt_B4Cutoff AS
(
SELECT DISTINCT APInv.APInvoiceID AS [Accounts Payable Identifier]
, SUM(CONVERT(Decimal(18,2),ISNULL(GBRcptA.GBankARRcptAllocAmount,0))) AS Payment_Amount_B4CutOff
FROM APInv 
INNER JOIN GBRcptA ON GBRcptA.GBankARRcptAllocInvID = APInv.APInvoiceID
WHERE 0=0
AND APInv.APInvoiceStatus=0
AND CONVERT(Decimal(18,2),ISNULL(APInv.APInvoiceTotBasePST,0)) + CONVERT(Decimal(18,2),ISNULL(APInv.APInvoiceTotGST,0)) - CONVERT(Decimal(18,2),ISNULL(APInv.APInvoiceTotDisc,0)) <> CONVERT(Decimal(18,2),0)
AND GBRcptA.GBankARRcptAllocStatus=0 
AND GBRcptA.GBankARRcptAllocDate<=CONCAT(YEAR(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1)), RIGHT(CONCAT('00',MONTH(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1))),2), RIGHT(CONCAT('00',DAY(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1))),2))
GROUP BY APInv.APInvoiceID
)

, CTE_AP_Out_Invs AS
(
SELECT AAPInvs.[Accounts Payable Identifier]
, LTRIM(RTRIM(Matter.MatterNum_Per_LOC)) AS [MatterFile#]
, AAPInvs.APInvoiceEntryDate AS [Bill Date]
, AAPInvs.APInvoiceDueDate AS [Due Date]
, CONVERT(NVARCHAR(MAX),ISNULL(LTRIM(RTRIM(GLAcct.GLAccountNickName)),'')) AS [Firm Expense COA#]
, (CASE WHEN GBAlloc.GBankAllocInfCheckID IS NOT NULL THEN LTRIM(RTRIM(GLAcct.GLAccountAcctName)) ELSE '' END) AS [Firm Expense COA Description]
, '' AS [Firm Expense Description]
, LTRIM(RTRIM(AAPInvs.APInvoiceInvNumr)) AS [Reference #]
, LTRIM(RTRIM(APVendLi.APVendorListSortName)) AS [Payee]
, LTRIM(RTRIM(AAPInvs.APInvoiceExpl)) AS [Memo]
, '' AS [Memo2]
, CONVERT(Decimal(18,2),AAPInvs.[Bill Amount]) AS [Bill Amount]
--, CONVERT(Decimal(18,2),AAPInvs.[Tax1 Amount]) AS [Tax1 Amount]
, ISNULL(CONVERT(Decimal(18,2),CTE_AP_Tax.[Tax1 Amount]),0) AS [Tax1 Amount]
, 0.00 AS [Tax2 Amount]
, CONVERT(Decimal(18,2),AAPInvs.[Total Bill Amount]) AS [Total Bill Amount]
, CONVERT(Decimal(18,2),ISNULL(GBAlloc.GBankAllocInfAmount,0)) AS COA_Alloc_Amount
, CONVERT(Decimal(18,2),ISNULL(PymntB4CO.Payment_Amount_B4CutOff,0)) AS Payment_Amount_B4CutOff
, GBAlloc.GBankAllocInfAllocID AS [Entry#]
, (CONVERT(Decimal(18,2),ISNULL(GBAlloc.GBankAllocInfAmount,0))+ISNULL(CONVERT(Decimal(18,2),CTE_AP_Tax.[Tax1 Amount]),0))-CONVERT(Decimal(18,2),ISNULL(PymntB4CO.Payment_Amount_B4CutOff,0)) AS [Total Outstanding]
--, GBAlloc.GBankAllocInfAllocID as [Hard Cost Identifier]
, EXPNSE.[Expense-Key] as [Hard Cost Identifier1]
, EXPNSE.[Matter File#] as [Matter File#]
, EXPNSE.[Matter ID] AS [Matter-Key]
, EXPNSE.[Client Name] as [ClientInfoSortName]
, EXPNSE.[Matter Name] as [Matter Name]
, EXPNSE.[Matter Status] as [Matter Status]
, EXPNSE.[Timekeeper-Name] as [Timekeeper-Name]
, EXPNSE.[Billing-Type] as [Billing-Type]
, EXPNSE.[Date] as [Expense Date]
, EXPNSE.Quantity as [Quantity]
, EXPNSE.Price as [Price]
, EXPNSE.Amount as [Expense Amount]
, EXPNSE.[Tax1-Rate] as [Tax1-Rate]
, 0 as [Tax2-Rate]
, EXPNSE.[ExpenseCode] as [ExpenseCode]
, EXPNSE.[Expense-Name] as [Expense-Name]
, EXPNSE.[Description] as [Description]
, EXPNSE.[Notes] AS [Notes]
, EXPNSE.[Taxable/Non-Taxable] AS [Taxable/Non-Taxable]

FROM CTE_All_AP_Invs AS AAPInvs
LEFT OUTER JOIN CTE_AP_Pymnt_B4Cutoff AS PymntB4CO ON AAPInvs.[Accounts Payable Identifier] = PymntB4CO.[Accounts Payable Identifier]
LEFT OUTER JOIN GBAlloc ON GBAlloc.GBankAllocInfCheckID = AAPInvs.[Accounts Payable Identifier]
LEFT OUTER JOIN CTE_AP_Tax ON CTE_AP_Tax.GBankAllocInfCheckID=AAPInvs.[Accounts Payable Identifier] AND CTE_AP_Tax.GBankAllocInfAmount=GBAlloc.GBankAllocInfAmount AND CTE_AP_Tax.GBankAllocInfAllocID = GBAlloc.GBankAllocInfAllocID
LEFT OUTER JOIN GLAcct ON GLAcct.GLAcctID = GBAlloc.GBankAllocInfGLID
LEFT OUTER JOIN APVendLi ON APVendLi.APVendorListID = AAPInvs.APInvoiceVendorID
LEFT OUTER JOIN [02_Matter] AS Matter ON Matter.MatterID = GBAlloc.MatterID
--LEFT OUTER JOIN [dbo].[16_All_EXP_verify] AS EXPNSE ON EXPNSE.[Expense-Key]=GBankAllocInfAllocID
LEFT OUTER JOIN [dbo].[17_All_EXP_HoldFlag] AS EXPNSE ON EXPNSE.[Expense-Key]=GBAlloc.GBankAllocInfAllocID
--LEFT OUTER JOIN dbo.TranIDX ON dbo.TranIDX.TranIndexSequenceID = dbo.GBAlloc.GBankAllocInfAllocID
--LEFT OUTER JOIN dbo.ActCode ON dbo.GBAlloc.GBankAllocInfActivityID = dbo.ActCode.ActivityCodesID
WHERE AAPInvs.[Total Bill Amount] - ISNULL(PymntB4CO.Payment_Amount_B4CutOff,0) <> CONVERT(Decimal(18,2),0)
AND GBAlloc.GBankAllocInfStatus=0
AND CONVERT(Decimal(18,2),ISNULL(GBAlloc.GBankAllocInfAmount,0)) <> CONVERT(Decimal(18,2),AAPInvs.[Tax1 Amount])

)

SELECT * FROM CTE_AP_Out_Invs 


GO


IF object_ID(N'[dbo].[0017_tabs_TrustAndRetainer]') IS NOT NULL 
           DROP VIEW [dbo].[0017_tabs_TrustAndRetainer]
GO

-- 0017_tabs_TrustAndRetainer
CREATE   VIEW dbo.[0017_tabs_TrustAndRetainer] AS
SELECT * FROM dbo.vw_Adapter_TrustAndRetainer;

GO


IF object_ID(N'[dbo].[17_1_SoftCost_HoldFlag_EXP]') IS NOT NULL 
           DROP VIEW [dbo].[17_1_SoftCost_HoldFlag_EXP]
GO

CREATE   VIEW [dbo].[17_1_SoftCost_HoldFlag_EXP]
AS
--Records not covered in Hard cost view
WITH CTE AS(
SELECT  GBankAllocInfAmount,GBankAllocInfCheckID
FROM dbo.GBComm RIGHT OUTER JOIN
 dbo.GBAlloc   ON dbo.GBComm.GBankCommInfID = dbo.GBAlloc.GBankAllocInfCheckID
  left outer join
 dbo.GLAcct on dbo.GBAlloc.GBankAllocInfGLID=dbo.GLAcct.GLAcctID
 WHERE (dbo.GBAlloc.GBankAllocInfStatus = 0)
AND (CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650)
 THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END <> 0)
AND (dbo.GBAlloc.GBankAllocInfInvID = 0)
and (dbo.GBAlloc.GBankAllocInfEntryType <> 1600)
and dbo.GLAcct.glaccountnickname ='2400'
) 
 , CTE_AMT AS( SELECT  dbo.GBAlloc.GBankAllocInfAmount,GBankAllocInfCheckID,dbo.GBAlloc.GBankAllocInfAllocID
FROM dbo.GBComm RIGHT OUTER JOIN
 dbo.GBAlloc   ON dbo.GBComm.GBankCommInfID = dbo.GBAlloc.GBankAllocInfCheckID
  left outer join
 dbo.GLAcct on dbo.GBAlloc.GBankAllocInfGLID=dbo.GLAcct.GLAcctID
 WHERE (dbo.GBAlloc.GBankAllocInfStatus = 0)
AND (CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) 
 THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END <> 0)
AND (dbo.GBAlloc.GBankAllocInfInvID = 0)
and (dbo.GBAlloc.GBankAllocInfEntryType <> 1600)
and MatterID<>'0'
), CTE_MatterTotal AS(
 select sum(CONVERT(DECIMAL(18,2),CASE WHEN 
 (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END)) total
 ,matterid
 from GBAlloc
where (dbo.GBAlloc.GBankAllocInfStatus = 0)
--and (dbo.GBAlloc.GBankAllocInfHoldFlag = 0)
AND (CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END <> 0)
AND (dbo.GBAlloc.GBankAllocInfInvID = 0)
group by matterid
having sum(CONVERT(DECIMAL(18,2),CASE WHEN 
 (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END))<>0
 )
SELECT 
dbo.GBAlloc.GBankAllocInfAllocID AS [Expense-Key]
, dbo.MattInf.MatterID AS [Matter ID]
, LTRIM(RTRIM(dbo.MattInf.MatterInfoMatterNum)) AS [Matter File#]
, LTRIM(RTRIM(dbo.ClntInf.ClientInfoSortName)) AS [Client Name]
, ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoFileDesc)), N'') AS [Matter Name]
, dbo.MattInf.MatterInfoStatus AS [Matter Status]
, LTRIM(RTRIM(dbo.LawInf.LawInfLawyerName)) AS [Timekeeper-Name]
, 'Billable' AS [Billing-Type]
, case when dbo.TranIDX.TranIndexDate<>0 then CONVERT(char(10), CONVERT(datetime, CONVERT(char(8), dbo.TranIDX.TranIndexDate)), 110) else '' end AS [Date]
, CONVERT(DECIMAL(18,2),CASE WHEN (GBankAllocInfQuantity = 0) THEN 1 ELSE GBankAllocInfQuantity END) AS Quantity
, CONVERT(DECIMAL(18,2),CASE WHEN (GBankAllocInfRate = 0) THEN GBankAllocInfAmount ELSE GBankAllocInfRate END) AS Price
--, dbo.MattInf.MatterInfoGSTDisbs as [Tax1-Rate]
,(CASE WHEN GBAlloc.GBankAllocInfGSTCat IN (78,110) THEN 0 ELSE dbo.MattInf.MatterInfoGSTDisbs END) as [Tax1-Rate]
--, dbo.MattInf.MatterInfoSalesTaxDisbs AS [Tax2-Rate]
,(CASE WHEN GBAlloc.GBankAllocInfGSTCat IN (78,110) THEN 0 ELSE dbo.MattInf.MatterInfoSalesTaxDisbs END) as [Tax2-Rate]
, (CASE WHEN GBAlloc.GBankAllocInfGSTCat IN (78,110) THEN 'Non-Taxable' ELSE 'Taxable' END) AS [Taxable/Non-Taxable]
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesNickname)), N'') as [ExpenseCode]
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesName)), N'') AS [Expense-Name]
,LTRIM(RTRIM((CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(GBAlloc.GBankAllocInfExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),GBAlloc.GBankAllocInfExplanation)) ELSE ISNULL(GBAlloc.GBankAllocInfExplanation, ActCode.ActivityCodesName) END))) AS [Description]
, CASE WHEN (GBankAllocInfEntryType = 1600) 
 THEN '' ELSE 'Migrated Hard Cost' END AS [Notes]
, CONVERT(DECIMAL(18,2),CASE WHEN  (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) 
 THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END) AS Amount
 ,ISNULL(LTRIM(RTRIM(dbo.GBComm.GBankCommInfPaidTo)), '') AS [Paid To]
 ,LTRIM(RTRIM(dbo.GLAcct.GLAccountNickName)) as GLNickName
,LTRIM(RTRIM(dbo.GLAcct.GLAccountAcctName)) as GLName
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesName)), N'') AS Expense_Code_Name
, CASE WHEN (GBankAllocInfEntryType = 1600)  THEN 'Soft' ELSE 'Hard' END AS [Hard/Soft]
, dbo.MattInf.MatterInfoGSTDisbs 
, dbo.MattInf.MatterInfoSalesTaxDisbs 
FROM dbo.GBComm RIGHT OUTER JOIN
 dbo.TranIDX INNER JOIN
 dbo.GBAlloc ON dbo.TranIDX.TranIndexSequenceID = dbo.GBAlloc.GBankAllocInfAllocID INNER JOIN
 dbo.LawInf INNER JOIN
 dbo.MattInf LEFT OUTER JOIN
 dbo.ClntInf ON dbo.MattInf.ClientInfoClientID = dbo.ClntInf.ClientInfoClientID ON dbo.LawInf.LawyerID = dbo.MattInf.MatterInfoRespLwyr ON dbo.TranIDX.MatterID = dbo.MattInf.MatterID ON
 dbo.GBComm.GBankCommInfID = dbo.GBAlloc.GBankAllocInfCheckID LEFT OUTER JOIN
 dbo.ActCode ON dbo.GBAlloc.GBankAllocInfActivityID = dbo.ActCode.ActivityCodesID left outer join
 dbo.GLAcct on dbo.GBAlloc.GBankAllocInfGLID=dbo.GLAcct.GLAcctID
 left outer join [dbo].[GBAcctI] on [dbo].[GBAcctI].GBankAcctInfBankAccountID=dbo.GBComm.GBankCommInfAccountID
 LEFT OUTER JOIN APInv ON APInv.APInvoiceID = GBAlloc.GBankAllocInfCheckID
 LEFT OUTER JOIN APVendLi ON APInv.APInvoiceVendorID = APVendLi.APVendorListID
 WHERE (dbo.GBAlloc.GBankAllocInfStatus = 0)
 --and (dbo.GBAlloc.GBankAllocInfHoldFlag = 0)
AND (CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END <> 0)
AND (dbo.GBAlloc.GBankAllocInfInvID = 0)
--AND (dbo.MattInf.MatterInfoStatus = 0)
AND (dbo.MattInf.MatterInfoStatus <>2)
and (dbo.GBAlloc.GBankAllocInfEntryType <> 1600)
and dbo.GBAlloc.GBankAllocInfAllocID not in (select distinct [Entry#] from [19_AP_Invoices_HoldFlag])
and (isnull(LTRIM(RTRIM([dbo].[GBAcctI].GBankAcctInfNickName)),'')='' and dbo.GBAlloc.GBankAllocInfAllocID not in (select distinct [Entry#] from [19_AP_Invoices_HoldFlag]))
and exists (select MatterID from CTE_MatterTotal where CTE_MatterTotal.MatterID=dbo.MattInf.MatterID)

UNION ALL
--Negative Hard cost
SELECT 
dbo.GBAlloc.GBankAllocInfAllocID AS [Expense-Key]
, dbo.MattInf.MatterID AS [Matter ID]
, LTRIM(RTRIM(dbo.MattInf.MatterInfoMatterNum)) AS [Matter File#]
, LTRIM(RTRIM(dbo.ClntInf.ClientInfoSortName)) AS [Client Name]
, ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoFileDesc)), N'') AS [Matter Name]
, dbo.MattInf.MatterInfoStatus AS [Matter Status]
, LTRIM(RTRIM(dbo.LawInf.LawInfLawyerName)) AS [Timekeeper-Name]
, 'Billable' AS [Billing-Type]
, case when dbo.TranIDX.TranIndexDate<>0 then CONVERT(char(10), CONVERT(datetime, CONVERT(char(8), dbo.TranIDX.TranIndexDate)), 110) else '' end AS [Date]
, CONVERT(DECIMAL(18,2),CASE WHEN (GBankAllocInfQuantity = 0) THEN 1 ELSE GBankAllocInfQuantity END) AS Quantity
, CONVERT(DECIMAL(18,2),CASE WHEN (GBankAllocInfRate = 0) THEN GBankAllocInfAmount ELSE GBankAllocInfRate END) AS Price
--, dbo.MattInf.MatterInfoGSTDisbs as [Tax1-Rate]
,(CASE WHEN GBAlloc.GBankAllocInfGSTCat IN (78,110) THEN 0 ELSE dbo.MattInf.MatterInfoGSTDisbs END) as [Tax1-Rate]
--, dbo.MattInf.MatterInfoSalesTaxDisbs AS [Tax2-Rate]
,(CASE WHEN GBAlloc.GBankAllocInfGSTCat IN (78,110) THEN 0 ELSE dbo.MattInf.MatterInfoSalesTaxDisbs END) as [Tax2-Rate]
, (CASE WHEN GBAlloc.GBankAllocInfGSTCat IN (78,110) THEN 'Non-Taxable' ELSE 'Taxable' END) AS [Taxable/Non-Taxable]
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesNickname)), N'') as [ExpenseCode]
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesName)), N'') AS [Expense-Name]
,LTRIM(RTRIM((CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(GBAlloc.GBankAllocInfExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),GBAlloc.GBankAllocInfExplanation)) ELSE ISNULL(GBAlloc.GBankAllocInfExplanation, ActCode.ActivityCodesName) END))) AS [Description]
, CASE WHEN (GBankAllocInfEntryType = 1600) 
 THEN '' ELSE 'Migrated Hard Cost' END AS [Notes]
, CONVERT(DECIMAL(18,2),CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) 
 THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END) AS Amount
 ,ISNULL(LTRIM(RTRIM(dbo.GBComm.GBankCommInfPaidTo)), '') AS [Paid To]
 ,LTRIM(RTRIM(dbo.GLAcct.GLAccountNickName)) as GLNickName
,LTRIM(RTRIM(dbo.GLAcct.GLAccountAcctName)) as GLName
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesName)), N'') AS Expense_Code_Name
, CASE WHEN (GBankAllocInfEntryType = 1600)  THEN 'Soft' ELSE 'Hard' END AS [Hard/Soft]
, dbo.MattInf.MatterInfoGSTDisbs 
, dbo.MattInf.MatterInfoSalesTaxDisbs 
FROM dbo.GBComm RIGHT OUTER JOIN
 dbo.TranIDX INNER JOIN
 dbo.GBAlloc ON dbo.TranIDX.TranIndexSequenceID = dbo.GBAlloc.GBankAllocInfAllocID INNER JOIN
 dbo.LawInf INNER JOIN
 dbo.MattInf LEFT OUTER JOIN
dbo.ClntInf ON dbo.MattInf.ClientInfoClientID = dbo.ClntInf.ClientInfoClientID ON dbo.LawInf.LawyerID = dbo.MattInf.MatterInfoRespLwyr ON dbo.TranIDX.MatterID = dbo.MattInf.MatterID ON
 dbo.GBComm.GBankCommInfID = dbo.GBAlloc.GBankAllocInfCheckID LEFT OUTER JOIN
 dbo.ActCode ON dbo.GBAlloc.GBankAllocInfActivityID = dbo.ActCode.ActivityCodesID left outer join
 dbo.GLAcct on dbo.GBAlloc.GBankAllocInfGLID=dbo.GLAcct.GLAcctID
 left outer join [dbo].[GBAcctI] on [dbo].[GBAcctI].GBankAcctInfBankAccountID=dbo.GBComm.GBankCommInfAccountID
 LEFT OUTER JOIN APInv ON APInv.APInvoiceID = GBAlloc.GBankAllocInfCheckID
 LEFT OUTER JOIN APVendLi ON APInv.APInvoiceVendorID = APVendLi.APVendorListID
 --left outer join CTE_MatterTotal on CTE_MatterTotal.MatterID=dbo.MattInf.MatterID
 WHERE (dbo.GBAlloc.GBankAllocInfStatus = 0)
 --and (dbo.GBAlloc.GBankAllocInfHoldFlag = 0)
AND (CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END <> 0)
AND (dbo.GBAlloc.GBankAllocInfInvID = 0)
--AND (dbo.MattInf.MatterInfoStatus = 0)
AND (dbo.MattInf.MatterInfoStatus <>2)
and (dbo.GBAlloc.GBankAllocInfEntryType <> 1600)
and dbo.GBAlloc.GBankAllocInfAllocID not in (select distinct [entry#] from [19_AP_Invoices_HoldFlag])
and (isnull(LTRIM(RTRIM([dbo].[GBAcctI].GBankAcctInfNickName)),'')<>'' and dbo.GBAlloc.GBankAllocInfAllocID not in (select distinct [entry#] from [19_AP_Invoices_HoldFlag]))
and exists (select MatterID from CTE_MatterTotal where CTE_MatterTotal.MatterID=dbo.MattInf.MatterID)
--and (isnull(LTRIM(RTRIM([dbo].[GBAcctI].GBankAcctInfNickName)),'')<>''and ISNULL(APInv.APInvoiceInvNumr,'') <> '')
and CONVERT(DECIMAL(18,2),CASE WHEN 
 (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END)<0

UNION ALL

--Soft Cost Expense
SELECT 
dbo.GBAlloc.GBankAllocInfAllocID AS [Expense-Key]
, dbo.MattInf.MatterID AS [Matter ID]
, LTRIM(RTRIM(dbo.MattInf.MatterInfoMatterNum)) AS [Matter File#]
, LTRIM(RTRIM(dbo.ClntInf.ClientInfoSortName)) AS [Client Name]
, ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoFileDesc)), N'') AS [Matter Name]
, dbo.MattInf.MatterInfoStatus AS [Matter Status]
, LTRIM(RTRIM(dbo.LawInf.LawInfLawyerName)) AS [Timekeeper-Name]
, 'Billable' AS [Billing-Type]
, case when dbo.TranIDX.TranIndexDate<>0 then CONVERT(char(10), CONVERT(datetime, CONVERT(char(8), dbo.TranIDX.TranIndexDate)), 110) else '' end AS [Date]
, CONVERT(DECIMAL(18,2),CASE WHEN (GBankAllocInfQuantity = 0) THEN 1 ELSE GBankAllocInfQuantity END) AS Quantity
, CONVERT(DECIMAL(18,2),CASE WHEN (GBankAllocInfRate = 0) THEN GBankAllocInfAmount ELSE GBankAllocInfRate END) AS Price
--, dbo.MattInf.MatterInfoGSTDisbs as [Tax1-Rate]
,(CASE WHEN GBAlloc.GBankAllocInfGSTCat IN (78,110) THEN 0 ELSE dbo.MattInf.MatterInfoGSTDisbs END) as [Tax1-Rate]
--, dbo.MattInf.MatterInfoSalesTaxDisbs AS [Tax2-Rate]
,(CASE WHEN GBAlloc.GBankAllocInfGSTCat IN (78,110) THEN 0 ELSE dbo.MattInf.MatterInfoSalesTaxDisbs END) as [Tax2-Rate]
, (CASE WHEN GBAlloc.GBankAllocInfGSTCat IN (78,110) THEN 'Non-Taxable' ELSE 'Taxable' END) AS [Taxable/Non-Taxable]
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesNickname)), N'') as [ExpenseCode]
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesName)), N'') AS [Expense-Name]
,LTRIM(RTRIM((CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(GBAlloc.GBankAllocInfExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),GBAlloc.GBankAllocInfExplanation)) ELSE ISNULL(GBAlloc.GBankAllocInfExplanation, ActCode.ActivityCodesName) END))) AS [Description]
, CASE WHEN (GBankAllocInfEntryType = 1600) 
 THEN '' ELSE 'Migrated Hard Cost' END AS [Notes]
, CONVERT(DECIMAL(18,2),CASE WHEN  (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) 
 THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END) AS Amount
 ,ISNULL(LTRIM(RTRIM(dbo.GBComm.GBankCommInfPaidTo)), '') AS [Paid To]
 ,LTRIM(RTRIM(dbo.GLAcct.GLAccountNickName)) as GLNickName
,LTRIM(RTRIM(dbo.GLAcct.GLAccountAcctName)) as GLName
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesName)), N'') AS Expense_Code_Name
, CASE WHEN (GBankAllocInfEntryType = 1600)  THEN 'Soft' ELSE 'Hard' END AS [Hard/Soft]
, dbo.MattInf.MatterInfoGSTDisbs 
, dbo.MattInf.MatterInfoSalesTaxDisbs 
FROM dbo.GBComm RIGHT OUTER JOIN
 dbo.TranIDX INNER JOIN
 dbo.GBAlloc ON dbo.TranIDX.TranIndexSequenceID = dbo.GBAlloc.GBankAllocInfAllocID LEFT OUTER JOIN
 dbo.LawInf LEFT OUTER JOIN
 dbo.MattInf LEFT OUTER JOIN
 dbo.ClntInf ON dbo.MattInf.ClientInfoClientID = dbo.ClntInf.ClientInfoClientID ON dbo.LawInf.LawyerID = dbo.MattInf.MatterInfoRespLwyr ON dbo.TranIDX.MatterID = dbo.MattInf.MatterID ON 
 dbo.GBComm.GBankCommInfID = dbo.GBAlloc.GBankAllocInfCheckID LEFT OUTER JOIN
 dbo.ActCode ON dbo.GBAlloc.GBankAllocInfActivityID = dbo.ActCode.ActivityCodesID
 --left outer join CTE_Explanation on dbo.GBAlloc.GBankAllocInfAllocID = CTE_Explanation.GBankAllocInfAllocID
 left outer join dbo.GLAcct on dbo.GBAlloc.GBankAllocInfGLID=dbo.GLAcct.GLAcctID
 left outer join [dbo].[GBAcctI] on [dbo].[GBAcctI].GBankAcctInfBankAccountID=dbo.GBComm.GBankCommInfAccountID
WHERE (dbo.GBAlloc.GBankAllocInfStatus = 0)
--and (dbo.GBAlloc.GBankAllocInfHoldFlag = 0)
AND (CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) 
 --OR
 --(dbo.GBAlloc.GBankAllocInfEntryType = 2000) OR
 --(dbo.GBAlloc.GBankAllocInfEntryType = 2001) 
 THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END <> 0) 
AND (dbo.GBAlloc.GBankAllocInfInvID = 0) 
--AND (dbo.MattInf.MatterInfoStatus = 0)
AND (dbo.MattInf.MatterInfoStatus <>2)
and GBankAllocInfEntryType = 1600
and exists (select MatterID from CTE_MatterTotal where CTE_MatterTotal.MatterID=dbo.MattInf.MatterID)


GO


IF object_ID(N'[dbo].[0018_tabs_Archive]') IS NOT NULL 
           DROP VIEW [dbo].[0018_tabs_Archive]
GO
CREATE   VIEW dbo.[0018_tabs_Archive] AS
WITH ArchiveCTE AS (
    SELECT 
        ROW_NUMBER() OVER (ORDER BY m.[Matter-Key (Do not change)])              AS SourceID,
        REPLACE(m.[Matter File #], '-', '.')                                     AS CLIENT_ID,
        RIGHT(SPACE(6) + CAST(m.Client_No AS VARCHAR(6)), 6)                    AS CLIENT,
        RIGHT(SPACE(3) + RIGHT(RTRIM(m.MatterInfoMatterNum), 3), 3)              AS MATTER,
        LEFT(ISNULL(m.[Matter Name], ''), 50)                                    AS MATT_NAME,
        CASE 
            WHEN LEN(CAST(m.Matter_Destroy_Date AS VARCHAR(20))) = 8 AND ISNUMERIC(CAST(m.Matter_Destroy_Date AS VARCHAR(20))) = 1
            THEN STUFF(STUFF(CAST(m.Matter_Destroy_Date AS VARCHAR(20)), 5, 0, '-'), 8, 0, '-')
            WHEN ISDATE(m.Matter_Destroy_Date) = 1 
            THEN CONVERT(VARCHAR(10), CAST(m.Matter_Destroy_Date AS DATE), 120) 
            ELSE '' 
        END                                                                     AS ARCHIVE_DATE,
        'Y'                                                                     AS IS_ARCHIVED
    FROM dbo.[02_Matter] m
    WHERE UPPER(RTRIM(m.Status)) IN ('INACTIVE', 'CLOSED', 'ARCHIVED')
       OR m.Status = '1'
       OR m.Matter_Destroy_Date IS NOT NULL
)
SELECT * FROM ArchiveCTE;

GO


IF object_ID(N'[dbo].[17_2_HardCost_HoldFlag_EXP]') IS NOT NULL 
           DROP VIEW [dbo].[17_2_HardCost_HoldFlag_EXP]
GO

CREATE   VIEW [dbo].[17_2_HardCost_HoldFlag_EXP]
AS

WITH CTE AS(
SELECT  GBankAllocInfAmount,GBankAllocInfCheckID
FROM dbo.GBComm RIGHT OUTER JOIN
 dbo.GBAlloc   ON dbo.GBComm.GBankCommInfID = dbo.GBAlloc.GBankAllocInfCheckID
  left outer join
 dbo.GLAcct on dbo.GBAlloc.GBankAllocInfGLID=dbo.GLAcct.GLAcctID
 WHERE (dbo.GBAlloc.GBankAllocInfStatus = 0)
AND (CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650)
 THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END <> 0)
AND (dbo.GBAlloc.GBankAllocInfInvID = 0)
and (dbo.GBAlloc.GBankAllocInfEntryType <> 1600)
and dbo.GLAcct.glaccountnickname ='2400'
) 
 , CTE_AMT AS( SELECT  dbo.GBAlloc.GBankAllocInfAmount,GBankAllocInfCheckID,dbo.GBAlloc.GBankAllocInfAllocID
FROM dbo.GBComm RIGHT OUTER JOIN
 dbo.GBAlloc   ON dbo.GBComm.GBankCommInfID = dbo.GBAlloc.GBankAllocInfCheckID
  left outer join
 dbo.GLAcct on dbo.GBAlloc.GBankAllocInfGLID=dbo.GLAcct.GLAcctID
 WHERE (dbo.GBAlloc.GBankAllocInfStatus = 0)
AND (CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) 
 THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END <> 0)
AND (dbo.GBAlloc.GBankAllocInfInvID = 0)
and (dbo.GBAlloc.GBankAllocInfEntryType <> 1600)
and MatterID<>'0'
)
 , CTE_MatterTotal AS(
 select sum(CONVERT(DECIMAL(18,2),CASE WHEN 
 (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END)) total
 ,matterid
 from GBAlloc
where (dbo.GBAlloc.GBankAllocInfStatus = 0)
--and (dbo.GBAlloc.GBankAllocInfHoldFlag = 0)
AND (CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END <> 0)
AND (dbo.GBAlloc.GBankAllocInfInvID = 0)
group by matterid
having sum(CONVERT(DECIMAL(18,2),CASE WHEN 
 (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END))<>0
 )
SELECT DISTINCT dbo.GBAlloc.GBankAllocInfAllocID AS [Hard Cost Identifier]
, dbo.MattInf.MatterID AS [Matter Identifier]
, dbo.MattInf.MatterID AS [Matter ID]
, LTRIM(RTRIM(dbo.MattInf.MatterInfoMatterNum)) AS MatterFileNumber
, ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoFileDesc)), N'') AS MatterName
, LTRIM(RTRIM(dbo.LawInf.LawInfLawyerName)) AS [Timekeeper-Name]
, 'Billable' AS [Billing-Type]
, case when dbo.TranIDX.TranIndexDate<>0 then CONVERT(char(10), CONVERT(datetime, CONVERT(char(8), dbo.TranIDX.TranIndexDate)), 110) else '' end AS [Expense Date]
, CONVERT(DECIMAL(18,2),CASE WHEN (dbo.GBAlloc.GBankAllocInfQuantity = 0) THEN 1 ELSE dbo.GBAlloc.GBankAllocInfQuantity END) AS Quantity
, CONVERT(DECIMAL(18,2),CASE WHEN (dbo.GBAlloc.GBankAllocInfRate = 0) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE dbo.GBAlloc.GBankAllocInfRate END) AS Price
,CONVERT(DECIMAL(18,2),CASE WHEN 
 (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END) AS [Expense Amount]
--, dbo.MattInf.MatterInfoGSTDisbs as [Tax1-Rate]
,(CASE WHEN GBAlloc.GBankAllocInfGSTCat IN (78,110) THEN 0 ELSE dbo.MattInf.MatterInfoGSTDisbs END) as [Tax1-Rate]
--, dbo.MattInf.MatterInfoSalesTaxDisbs AS [Tax2-Rate]
,(CASE WHEN GBAlloc.GBankAllocInfGSTCat IN (78,110) THEN 0 ELSE dbo.MattInf.MatterInfoSalesTaxDisbs END) as [Tax2-Rate]
, (CASE WHEN GBAlloc.GBankAllocInfGSTCat IN (78,110) THEN 'Non-Taxable' ELSE 'Taxable' END) AS [Taxable/Non-Taxable]
, '' AS [ExpenseCode]
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesName)), N'') AS [Expense-Name]
, LTRIM(RTRIM(CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(GBAlloc.GBankAllocInfExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),GBAlloc.GBankAllocInfExplanation)) ELSE ISNULL(GBAlloc.GBankAllocInfExplanation, ActCode.ActivityCodesName) END)) AS [Description]
, dbo.gballoc.GBankAllocInfCheckID as [Bank Identifier]
, TranIDX.TranIndexDate AS [Payment Date]
, LTRIM(RTRIM([dbo].[GBAcctI].GBankAcctInfNickName)) AS [Bank COA #]
, LTRIM(RTRIM([dbo].[GBAcctI].GBankAcctInfBank)) AS [Bank Name]
, '' AS [Transaction Type]
, (CASE dbo.GBComm.GBankCommInfCashOrCheck WHEN 0 THEN 'None' 
  WHEN 1 THEN 'Cheque' WHEN 2 THEN 'Cash' WHEN 3 THEN 'Credit Card'
  WHEN 4 THEN 'Other' WHEN 5 THEN 'Bank Cheque' WHEN 6 THEN 'Direct Deposit'
  WHEN 7 THEN 'Money Order' WHEN 8 THEN 'Wire' WHEN 9 THEN 'Certified Cheque'
  WHEN 11 THEN 'e-Transfer' WHEN 12 THEN 'Debit'
 WHEN 13 THEN 'ACH/eCheque' WHEN 14 THEN 'PayPal'
 END) AS [Transaction Method]
, LTRIM(RTRIM(GBComm.GBankCommInfCheck)) AS [Reference #]
, LTRIM(RTRIM(GBComm.GBankCommInfPaidTo)) AS [Payee]
, LTRIM(RTRIM(CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(GBAlloc.GBankAllocInfExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),GBAlloc.GBankAllocInfExplanation)) ELSE ISNULL(GBAlloc.GBankAllocInfExplanation, ActCode.ActivityCodesName) END)) AS Memo
, GBAlloc.GBankAllocInfAmount AS [Payment Amount]
,CONVERT(DECIMAL(18,2),(SELECT (SELECT SUM(GBankAllocInfAmount) FROM CTE  WHERE CTE.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID)*((SELECT CONVERT(DECIMAL(18,2),(CTE_AMT.GBankAllocInfAmount*100)/(SELECT (CASE WHEN SUM(ISNULL(GBankAllocInfAmount,0))=0 THEN 1 ELSE SUM(ISNULL(GBankAllocInfAmount,0)) END) FROM CTE_AMT  WHERE CTE_AMT.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID)) FROM CTE_AMT  WHERE CTE_AMT.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID AND CTE_AMT.GBankAllocInfAllocID=dbo.GBAlloc.GBankAllocInfAllocID )/100) FROM CTE_AMT  WHERE CTE_AMT.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID AND CTE_AMT.GBankAllocInfAllocID=dbo.GBAlloc.GBankAllocInfAllocID)) AS [Tax1 Amount]
, 0 AS [Tax2 Amount]
,CONVERT(DECIMAL(18,2), CONVERT(DECIMAL(18,2),CASE WHEN 
(dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
(dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
(dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
(dbo.GBAlloc.GBankAllocInfEntryType = 1650) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END) + isnull((SELECT (SELECT SUM(GBankAllocInfAmount) FROM CTE  WHERE CTE.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID)*((SELECT CONVERT(DECIMAL(18,2),(CTE_AMT.GBankAllocInfAmount*100)/(SELECT (CASE WHEN SUM(ISNULL(GBankAllocInfAmount,0))=0 THEN 1 ELSE SUM(ISNULL(GBankAllocInfAmount,0)) END) FROM CTE_AMT  WHERE CTE_AMT.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID)) FROM CTE_AMT  WHERE CTE_AMT.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID AND CTE_AMT.GBankAllocInfAllocID=dbo.GBAlloc.GBankAllocInfAllocID )/100) FROM CTE_AMT  WHERE CTE_AMT.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID AND CTE_AMT.GBankAllocInfAllocID=dbo.GBAlloc.GBankAllocInfAllocID),0)) AS [Total Paid]

,(SELECT CONVERT(DECIMAL(18,2),(CTE_AMT.GBankAllocInfAmount*100)/(SELECT (CASE WHEN SUM(ISNULL(GBankAllocInfAmount,0))=0 THEN 1 ELSE SUM(ISNULL(GBankAllocInfAmount,0)) END) FROM CTE_AMT  WHERE CTE_AMT.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID)) FROM CTE_AMT  WHERE CTE_AMT.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID AND CTE_AMT.GBankAllocInfAllocID=dbo.GBAlloc.GBankAllocInfAllocID ) AS GSTPercentage
, dbo.GBAlloc.GBankAllocInfGSTCat
, ISNULL(LTRIM(RTRIM(dbo.GBComm.GBankCommInfPaidTo)), '') AS [Paid To ORG]
, CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 1600)  THEN 'Soft' ELSE 'Hard' END AS [Hard/Soft]
, CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 1600)  THEN '' ELSE 'Migrated Hard Cost' END AS [Notes]
, dbo.GBAlloc.GBankAllocInfEntryType
, dbo.GBAlloc.GBankAllocInfInvID
, dbo.MattInf.MatterInfoStatus AS Status, dbo.GBAlloc.GBankAllocInfHoldFlag
, dbo.MattInf.MatterInfoCreditHold
, dbo.GBAlloc.GBankAllocInfTaxStatus
, APInv.APInvoiceInvNumr
, LTRIM(RTRIM(APVendLi.APVendorListSortName)) AS APVendorListSortName
, LTRIM(RTRIM(GLAcct.GLAccountNickName)) AS GLAccountAcctNumber
, LTRIM(RTRIM(ISNULL(APVendLi.APVendorListSortName, GLAcct.GLAccountAcctName))) AS GLAccountAcctName
, dbo.MattInf.MatterInfoGSTDisbs 
, dbo.MattInf.MatterInfoSalesTaxDisbs 
FROM dbo.GBComm RIGHT OUTER JOIN
 dbo.TranIDX INNER JOIN
 dbo.GBAlloc ON dbo.TranIDX.TranIndexSequenceID = dbo.GBAlloc.GBankAllocInfAllocID INNER JOIN
 dbo.LawInf INNER JOIN
 dbo.MattInf ON dbo.LawInf.LawyerID = dbo.MattInf.MatterInfoRespLwyr ON dbo.TranIDX.MatterID = dbo.MattInf.MatterID ON
 dbo.GBComm.GBankCommInfID = dbo.GBAlloc.GBankAllocInfCheckID LEFT OUTER JOIN
 dbo.ActCode ON dbo.GBAlloc.GBankAllocInfActivityID = dbo.ActCode.ActivityCodesID left outer join
 dbo.GLAcct on dbo.GBAlloc.GBankAllocInfGLID=dbo.GLAcct.GLAcctID
 left outer join [dbo].[GBAcctI] on [dbo].[GBAcctI].GBankAcctInfBankAccountID=dbo.GBComm.GBankCommInfAccountID
 LEFT OUTER JOIN APInv ON APInv.APInvoiceID = GBAlloc.GBankAllocInfCheckID
 LEFT OUTER JOIN APVendLi ON APInv.APInvoiceVendorID = APVendLi.APVendorListID
 --left outer join CTE_MatterTotal on CTE_MatterTotal.MatterID=dbo.MattInf.MatterID
 WHERE (dbo.GBAlloc.GBankAllocInfStatus = 0)
--and (dbo.GBAlloc.GBankAllocInfHoldFlag = 0)
AND (CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END <> 0)
AND (dbo.GBAlloc.GBankAllocInfInvID = 0)
--AND (dbo.MattInf.MatterInfoStatus = 0)
AND (dbo.MattInf.MatterInfoStatus <>2)
and (dbo.GBAlloc.GBankAllocInfEntryType <> 1600)
and dbo.GBAlloc.GBankAllocInfAllocID not in (select distinct [entry#] from [19_AP_Invoices_HoldFlag])
and (isnull(LTRIM(RTRIM([dbo].[GBAcctI].GBankAcctInfNickName)),'')<>'' and dbo.GBAlloc.GBankAllocInfAllocID not in (select distinct [entry#] from [19_AP_Invoices_HoldFlag]))
and exists (select MatterID from CTE_MatterTotal where CTE_MatterTotal.MatterID=dbo.MattInf.MatterID)
--and (isnull(LTRIM(RTRIM([dbo].[GBAcctI].GBankAcctInfNickName)),'')<>''and ISNULL(APInv.APInvoiceInvNumr,'') <> '')
and CONVERT(DECIMAL(18,2),CASE WHEN 
 (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END)>0


GO


IF object_ID(N'[dbo].[0019_tabs_LedgerAllocation]') IS NOT NULL 
           DROP VIEW [dbo].[0019_tabs_LedgerAllocation]
GO
CREATE   VIEW dbo.[0019_tabs_LedgerAllocation] AS
WITH LedgerAllocCTE AS (
    SELECT 
        ROW_NUMBER() OVER (ORDER BY p.Entry_Number, p.Invoice_Number) AS SourceID,
        REPLACE(p.Matter_Number, '-', '.')                              AS CLIENT_ID,
        p.Invoice_Number                                               AS INVOICE,
        CAST(p.Entry_Number AS VARCHAR(50))                            AS ALLOC_REF,
        CASE 
            WHEN LEN(CAST(p.[Date] AS VARCHAR(20))) = 8 AND ISNUMERIC(CAST(p.[Date] AS VARCHAR(20))) = 1
            THEN STUFF(STUFF(CAST(p.[Date] AS VARCHAR(20)), 5, 0, '-'), 8, 0, '-')
            ELSE ISNULL(CAST(p.[Date] AS VARCHAR(50)), '')
        END                                                             AS [DATE],
        ISNULL(p.[Type], '')                                           AS ALLOC_TYPE,
        CAST(ISNULL(p.Amount, 0) AS DECIMAL(18,2))                     AS ALLOC_AMOUNT,
        LEFT(ISNULL(p.[Description], ''), 1024)                       AS DESCRIPTION
    FROM dbo.[39_All_Invoice_Payment_Allocation] p
)
SELECT * FROM LedgerAllocCTE;

GO


IF object_ID(N'[dbo].[17_3_All_HardCost_Verify_HoldFlag]') IS NOT NULL 
           DROP VIEW [dbo].[17_3_All_HardCost_Verify_HoldFlag]
GO

CREATE   VIEW [dbo].[17_3_All_HardCost_Verify_HoldFlag]
AS

WITH CTE AS(
SELECT  GBankAllocInfAmount,GBankAllocInfCheckID
FROM dbo.GBComm RIGHT OUTER JOIN
 dbo.GBAlloc   ON dbo.GBComm.GBankCommInfID = dbo.GBAlloc.GBankAllocInfCheckID
  left outer join
 dbo.GLAcct on dbo.GBAlloc.GBankAllocInfGLID=dbo.GLAcct.GLAcctID
 WHERE (dbo.GBAlloc.GBankAllocInfStatus = 0)
AND (CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650)
 THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END <> 0)
AND (dbo.GBAlloc.GBankAllocInfInvID = 0)
and (dbo.GBAlloc.GBankAllocInfEntryType <> 1600)
and dbo.GLAcct.glaccountnickname ='2400'
) 
 , CTE_AMT AS( SELECT  dbo.GBAlloc.GBankAllocInfAmount,GBankAllocInfCheckID,dbo.GBAlloc.GBankAllocInfAllocID
FROM dbo.GBComm RIGHT OUTER JOIN
 dbo.GBAlloc   ON dbo.GBComm.GBankCommInfID = dbo.GBAlloc.GBankAllocInfCheckID
  left outer join
 dbo.GLAcct on dbo.GBAlloc.GBankAllocInfGLID=dbo.GLAcct.GLAcctID
 WHERE (dbo.GBAlloc.GBankAllocInfStatus = 0)
AND (CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) 
 THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END <> 0)
AND (dbo.GBAlloc.GBankAllocInfInvID = 0)
and (dbo.GBAlloc.GBankAllocInfEntryType <> 1600)
and MatterID<>'0'
)
SELECT DISTINCT dbo.GBAlloc.GBankAllocInfAllocID AS [Hard Cost Identifier]
--, LTRIM(RTRIM(dbo.MattInf.MatterInfoMatterNum)) AS [Matter File#]
,LTRIM(RTRIM(CASE WHEN (dbo.MATTINF.MatterInfoStatus = 0) THEN dbo.MATTINF.MatterInfoMatterNum ELSE SUBSTRING(dbo.MATTINF.MatterInfoMatterNum, 3, 15) END)) AS [Matter File#]
, '' as [Client Name]
, ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoFileDesc)), N'') AS [Matter Name]
, dbo.MattInf.MatterInfoStatus as [Matter Status]
, LTRIM(RTRIM(dbo.LawInf.LawInfLawyerName)) AS [Timekeeper-Name]
, 'Billable' AS [Billing-Type]
, case when dbo.TranIDX.TranIndexDate<>0 then CONVERT(char(10), CONVERT(datetime, CONVERT(char(8), dbo.TranIDX.TranIndexDate)), 110) else '' end AS [Expense Date]
, CONVERT(DECIMAL(18,2),CASE WHEN (dbo.GBAlloc.GBankAllocInfQuantity = 0) THEN 1 ELSE dbo.GBAlloc.GBankAllocInfQuantity END) AS Quantity
, CONVERT(DECIMAL(18,2),CASE WHEN (dbo.GBAlloc.GBankAllocInfRate = 0) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE dbo.GBAlloc.GBankAllocInfRate END) AS Price
,CONVERT(DECIMAL(18,2),CASE WHEN 
 (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END) AS [Expense Amount]
,(CASE WHEN GBAlloc.GBankAllocInfGSTCat IN (78,110) THEN 0 ELSE dbo.MattInf.MatterInfoGSTDisbs END) AS [Tax1-Rate]
--, dbo.MattInf.MatterInfoGSTDisbs AS [Tax1-Rate]
,(CASE WHEN GBAlloc.GBankAllocInfGSTCat IN (78,110) THEN 0 ELSE dbo.MattInf.MatterInfoSalesTaxDisbs END) AS [Tax2-Rate]
--, dbo.MattInf.MatterInfoSalesTaxDisbs AS [Tax2-Rate]
, '' AS [ExpenseCode]
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesName)), N'') AS [Expense-Name]
, LTRIM(RTRIM(CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(GBAlloc.GBankAllocInfExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),GBAlloc.GBankAllocInfExplanation)) ELSE ISNULL(GBAlloc.GBankAllocInfExplanation, ActCode.ActivityCodesName) END)) AS [Description]
, CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 1600)  THEN '' ELSE 'Migrated Hard Cost' END AS [Notes]
, dbo.gballoc.GBankAllocInfCheckID as [Bank Identifier]
, TranIDX.TranIndexDate AS [Payment Date]
, LTRIM(RTRIM([dbo].[GBAcctI].GBankAcctInfNickName)) AS [Bank COA #]
, LTRIM(RTRIM([dbo].[GBAcctI].GBankAcctInfBank)) AS [Bank Name]
, '' as [Firm Expense COA#]
, '' as [Firm Expense COA Description]
, '' as [Firm Expense Description]
, '' AS [Transaction Type]
, (CASE dbo.GBComm.GBankCommInfCashOrCheck WHEN 0 THEN 'None' 
  WHEN 1 THEN 'Cheque' WHEN 2 THEN 'Cash' WHEN 3 THEN 'Credit Card'
  WHEN 4 THEN 'Other' WHEN 5 THEN 'Bank Cheque' WHEN 6 THEN 'Direct Deposit'
  WHEN 7 THEN 'Money Order' WHEN 8 THEN 'Wire' WHEN 9 THEN 'Certified Cheque'
  WHEN 11 THEN 'e-Transfer' WHEN 12 THEN 'Debit'
 WHEN 13 THEN 'ACH/eCheque' WHEN 14 THEN 'PayPal'
 END) AS [Transaction Method]
 , LTRIM(RTRIM(GBComm.GBankCommInfCheck)) AS [Reference #]
, LTRIM(RTRIM(GBComm.GBankCommInfPaidTo)) AS [Payee]
, LTRIM(RTRIM(CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(GBAlloc.GBankAllocInfExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),GBAlloc.GBankAllocInfExplanation)) ELSE ISNULL(GBAlloc.GBankAllocInfExplanation, ActCode.ActivityCodesName) END)) AS Memo
,'' as [Memo2]
, GBAlloc.GBankAllocInfAmount AS [Payment Amount]
,CONVERT(DECIMAL(18,2),(SELECT (SELECT SUM(GBankAllocInfAmount) FROM CTE  WHERE CTE.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID)*((SELECT CONVERT(DECIMAL(18,2),(CTE_AMT.GBankAllocInfAmount*100)/(SELECT (CASE WHEN SUM(ISNULL(GBankAllocInfAmount,0))=0 THEN 1 ELSE SUM(ISNULL(GBankAllocInfAmount,0)) END) FROM CTE_AMT  WHERE CTE_AMT.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID)) FROM CTE_AMT  WHERE CTE_AMT.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID AND CTE_AMT.GBankAllocInfAllocID=dbo.GBAlloc.GBankAllocInfAllocID )/100) FROM CTE_AMT  WHERE CTE_AMT.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID AND CTE_AMT.GBankAllocInfAllocID=dbo.GBAlloc.GBankAllocInfAllocID)) AS [Tax1 Amount]
, 0 AS [Tax2 Amount]
,CONVERT(DECIMAL(18,2), CONVERT(DECIMAL(18,2),CASE WHEN 
(dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
(dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
(dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
(dbo.GBAlloc.GBankAllocInfEntryType = 1650) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END) + isnull((SELECT (SELECT SUM(GBankAllocInfAmount) FROM CTE  WHERE CTE.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID)*((SELECT CONVERT(DECIMAL(18,2),(CTE_AMT.GBankAllocInfAmount*100)/(SELECT (CASE WHEN SUM(ISNULL(GBankAllocInfAmount,0))=0 THEN 1 ELSE SUM(ISNULL(GBankAllocInfAmount,0)) END) FROM CTE_AMT  WHERE CTE_AMT.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID)) FROM CTE_AMT  WHERE CTE_AMT.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID AND CTE_AMT.GBankAllocInfAllocID=dbo.GBAlloc.GBankAllocInfAllocID )/100) FROM CTE_AMT  WHERE CTE_AMT.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID AND CTE_AMT.GBankAllocInfAllocID=dbo.GBAlloc.GBankAllocInfAllocID),0)) AS [Total Paid]
,'' as [Cleared Date]
, dbo.MattInf.MatterID AS [Matter Identifier]
, dbo.MattInf.MatterID AS [Matter ID]
, (CASE WHEN GBAlloc.GBankAllocInfGSTCat IN (78,110) THEN 'Non-Taxable' ELSE 'Taxable' END) AS [Taxable/Non-Taxable]
,(SELECT CONVERT(DECIMAL(18,2),(CTE_AMT.GBankAllocInfAmount*100)/(SELECT (CASE WHEN SUM(ISNULL(GBankAllocInfAmount,0))=0 THEN 1 ELSE SUM(ISNULL(GBankAllocInfAmount,0)) END) FROM CTE_AMT  WHERE CTE_AMT.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID)) FROM CTE_AMT  WHERE CTE_AMT.GBankAllocInfCheckID = dbo.GBAlloc.GBankAllocInfCheckID AND CTE_AMT.GBankAllocInfAllocID=dbo.GBAlloc.GBankAllocInfAllocID ) AS GSTPercentage
, dbo.GBAlloc.GBankAllocInfGSTCat
, ISNULL(LTRIM(RTRIM(dbo.GBComm.GBankCommInfPaidTo)), '') AS [Paid To ORG]
, CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 1600)  THEN 'Soft' ELSE 'Hard' END AS [Hard/Soft]
, dbo.GBAlloc.GBankAllocInfEntryType
, dbo.GBAlloc.GBankAllocInfInvID
, dbo.GBAlloc.GBankAllocInfHoldFlag
, dbo.MattInf.MatterInfoCreditHold
, dbo.GBAlloc.GBankAllocInfTaxStatus
, APInv.APInvoiceInvNumr
, LTRIM(RTRIM(APVendLi.APVendorListSortName)) AS APVendorListSortName
, LTRIM(RTRIM(GLAcct.GLAccountNickName)) AS GLAccountAcctNumber
, LTRIM(RTRIM(ISNULL(APVendLi.APVendorListSortName, GLAcct.GLAccountAcctName))) AS GLAccountAcctName
, dbo.MattInf.MatterInfoGSTDisbs 
, dbo.MattInf.MatterInfoSalesTaxDisbs 
FROM dbo.GBComm RIGHT OUTER JOIN
 dbo.TranIDX INNER JOIN
 dbo.GBAlloc ON dbo.TranIDX.TranIndexSequenceID = dbo.GBAlloc.GBankAllocInfAllocID INNER JOIN
 dbo.LawInf INNER JOIN
 dbo.MattInf ON dbo.LawInf.LawyerID = dbo.MattInf.MatterInfoRespLwyr ON dbo.TranIDX.MatterID = dbo.MattInf.MatterID ON
 dbo.GBComm.GBankCommInfID = dbo.GBAlloc.GBankAllocInfCheckID LEFT OUTER JOIN
 dbo.ActCode ON dbo.GBAlloc.GBankAllocInfActivityID = dbo.ActCode.ActivityCodesID left outer join
 dbo.GLAcct on dbo.GBAlloc.GBankAllocInfGLID=dbo.GLAcct.GLAcctID
 left outer join [dbo].[GBAcctI] on [dbo].[GBAcctI].GBankAcctInfBankAccountID=dbo.GBComm.GBankCommInfAccountID
 LEFT OUTER JOIN APInv ON APInv.APInvoiceID = GBAlloc.GBankAllocInfCheckID
 LEFT OUTER JOIN APVendLi ON APInv.APInvoiceVendorID = APVendLi.APVendorListID
 WHERE (dbo.GBAlloc.GBankAllocInfStatus = 0)
AND (CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 1400) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 6500) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1600) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 1650) THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END <> 0)
AND (dbo.GBAlloc.GBankAllocInfInvID = 0)
--AND (dbo.MattInf.MatterInfoStatus = 0)
AND (dbo.MattInf.MatterInfoStatus <>2)
and (dbo.GBAlloc.GBankAllocInfEntryType <> 1600)


GO


IF object_ID(N'[dbo].[0020_tabs_StatementDetailAllocation]') IS NOT NULL 
           DROP VIEW [dbo].[0020_tabs_StatementDetailAllocation]
GO
CREATE   VIEW dbo.[0020_tabs_StatementDetailAllocation] AS
WITH StatementDetailCTE AS (
    SELECT
        ROW_NUMBER() OVER (ORDER BY b.[Invoice#], b.[Matter-Key])        AS SourceID,
        b.[Invoice#]                                                     AS INVOICE,
        REPLACE(ISNULL(b.MatterNumberOrig, b.[MatterFile#]), '-', '.')   AS CLIENT_ID,
        CASE 
            WHEN LEN(CAST(b.InvoiceDate AS VARCHAR(20))) = 8 AND ISNUMERIC(CAST(b.InvoiceDate AS VARCHAR(20))) = 1
            THEN STUFF(STUFF(CAST(b.InvoiceDate AS VARCHAR(20)), 5, 0, '-'), 8, 0, '-')
            ELSE ISNULL(CAST(b.InvoiceDate AS VARCHAR(50)), '')
        END                                                             AS INVOICE_DATE,
        ISNULL(b.[Type], '')                                            AS DETAIL_TYPE,
        CAST(ISNULL(b.Amount, 0) AS DECIMAL(18,2))                       AS BILLED_AMOUNT,
        LEFT(ISNULL(b.Description, ''), 1024)                            AS DESCRIPTION
    FROM dbo.[37_All_InvoiceBreakdown] b
    WHERE b.[Invoice#] IS NOT NULL
)
SELECT * FROM StatementDetailCTE;

GO


IF object_ID(N'[dbo].[20_AP_Payment_After_CutOff]') IS NOT NULL 
           DROP VIEW [dbo].[20_AP_Payment_After_CutOff]
GO

CREATE   VIEW [dbo].[20_AP_Payment_After_CutOff]
AS

WITH CTE_Memo AS
(
SELECT GBAlloc.GBankAllocInfCheckID, ROW_NUMBER() OVER(PARTITION BY GBAlloc.GBankAllocInfCheckID ORDER BY LEN(ISNULL(GBAlloc.GBankAllocInfExplanation,'')) DESC) AS SN
, GBAlloc.GBankAllocInfExplanation AS GBankAllocInfExplanation
FROM GBAlloc
INNER JOIN GBComm ON GBAlloc.GBankAllocInfCheckID = GBComm.GBankCommInfID

WHERE 0=0
AND GBAlloc.GBankAllocInfStatus = 0
AND GBComm.GBankCommInfStatus = 0

)
, CTE_Memo_Latest AS
(
SELECT * 
FROM CTE_Memo
WHERE SN=1
)

SELECT GBRcptA.GBankARRcptAllocInvID AS [Accounts Payable Identifier]
, GBRcptA.GBankARRcptAllocDate AS Payment_Date
, B.GBankAcctInfNickName AS BankNickName
, B.GBankAcctInfBank AS BankName
, (CASE WHEN GBComm.GBankCommInfCashOrCheck=1 THEN 'Cheque' END) AS [Payment Method]
, GBComm.GBankCommInfCheck AS [Reference#]
, GBComm.GBankCommInfPaidTo AS PaidTo
, GBRcptA.GBankARRcptAllocAmount AS Total_Amount
, GBComm.GBankCommInfID AS [Entry#]  
, GBA.GBankAllocInfExplanation AS Memo

FROM GBRcptA 
INNER JOIN APInv ON GBRcptA.GBankARRcptAllocInvID = APInv.APInvoiceID
INNER JOIN GBComm ON GBComm.GBankCommInfID = GBRcptA.GBankARRcptAllocCheckID
LEFT OUTER JOIN GBAcctI AS B ON B.GBankAcctInfBankAccountID = GBComm.GBankCommInfAccountID
LEFT OUTER JOIN CTE_Memo_Latest AS GBA ON GBA.GBankAllocInfCheckID = GBComm.GBankCommInfID

WHERE GBRcptA.GBankARRcptAllocStatus=0 
AND GBComm.GBankCommInfStatus=0
AND CONVERT(Decimal(18,2),GBRcptA.GBankARRcptAllocAmount)<>CONVERT(Decimal(18,2),0)
AND GBRcptA.GBankARRcptAllocDate>CONCAT(YEAR(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1)), RIGHT(CONCAT('00',MONTH(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1))),2), RIGHT(CONCAT('00',DAY(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1))),2))


GO


IF object_ID(N'[dbo].[0021_tabs_WriteOffs]') IS NOT NULL 
           DROP VIEW [dbo].[0021_tabs_WriteOffs]
GO
CREATE   VIEW dbo.[0021_tabs_WriteOffs] AS
WITH WriteOffsCTE AS (
    SELECT 
        ROW_NUMBER() OVER (ORDER BY p.Entry_Number, p.Invoice_Number) AS SourceID,
        REPLACE(p.Matter_Number, '-', '.')                              AS CLIENT_ID,
        p.Invoice_Number                                               AS INVOICE,
        CASE 
            WHEN LEN(CAST(p.[Date] AS VARCHAR(20))) = 8 AND ISNUMERIC(CAST(p.[Date] AS VARCHAR(20))) = 1
            THEN STUFF(STUFF(CAST(p.[Date] AS VARCHAR(20)), 5, 0, '-'), 8, 0, '-')
            ELSE ISNULL(CAST(p.[Date] AS VARCHAR(50)), '')
        END                                                             AS [DATE],
        'WO'                                                           AS ADJUSTMENT_TYPE,
        LEFT(ISNULL(p.[Description], 'Write-Off / Discount'), 100)      AS DESCR,
        CAST(ISNULL(p.Amount, 0) AS DECIMAL(18,2))                     AS WRITEOFF_AMT,
        CAST(CASE WHEN LOWER(p.[Type]) LIKE '%fee%' THEN ISNULL(p.Amount, 0) ELSE 0 END AS DECIMAL(18,2))  AS FEE_WRITEOFF,
        CAST(CASE WHEN LOWER(p.[Type]) LIKE '%disb%' OR LOWER(p.[Type]) LIKE '%exp%' THEN ISNULL(p.Amount, 0) ELSE 0 END AS DECIMAL(18,2)) AS COST_WRITEOFF
    FROM dbo.[39_All_Invoice_Payment_Allocation] p
    WHERE LOWER(p.[Type]) LIKE '%write%' 
       OR LOWER(p.[Type]) LIKE '%wo%'
       OR LOWER(p.[Type]) LIKE '%adj%'
       OR LOWER(p.[Description]) LIKE '%write%' 
       OR LOWER(p.[Description]) LIKE '%discount%'
       OR LOWER(p.[Description]) LIKE '%bad debt%'
)
SELECT * FROM WriteOffsCTE;

GO


IF object_ID(N'[dbo].[21_Static_AP_Invoices_Till]') IS NOT NULL 
           DROP VIEW [dbo].[21_Static_AP_Invoices_Till]
GO



CREATE       VIEW [dbo].[21_Static_AP_Invoices_Till]
AS
WITH CTE_All_AP_Invs AS
(
SELECT DISTINCT 
  APInv.APInvoiceID AS [Accounts Payable Identifier], APInv.APInvoiceVendorID, APInv.APInvoiceEntryDate, APInv.APInvoiceDueDate, APInv.APInvoiceInvNumr, APInv.APInvoiceExpl
, CONVERT(Decimal(18,2),ISNULL(APInv.APInvoiceTotBasePST,0)) - CONVERT(Decimal(18,2),ISNULL(APInv.APInvoiceTotDisc,0)) AS [Bill Amount]
, CONVERT(Decimal(18,2),ISNULL(APInv.APInvoiceTotGST,0)) AS [Tax1 Amount]
, CONVERT(Decimal(18,2),ISNULL(APInv.APInvoiceTotBasePST,0)) - CONVERT(Decimal(18,2),ISNULL(APInv.APInvoiceTotDisc,0)) + CONVERT(Decimal(18,2),ISNULL(APInv.APInvoiceTotGST,0)) AS [Total Bill Amount]
FROM APInv 
WHERE 0=0
AND APInv.APInvoiceStatus=0
AND CONVERT(Decimal(18,2),ISNULL(APInv.APInvoiceTotBasePST,0)) + CONVERT(Decimal(18,2),ISNULL(APInv.APInvoiceTotGST,0)) - CONVERT(Decimal(18,2),ISNULL(APInv.APInvoiceTotDisc,0)) <> CONVERT(Decimal(18,2),0)
)
,CTE_AP_Tax AS
(
SELECT DISTINCT GBankAllocInfCheckID,GBankAllocInfAmount,[Tax1 Amount]
FROM( 
		select GBankAllocInfCheckID,GBankAllocInfAmount ,CTE_All_AP_Invs.[Tax1 Amount]
		, RANK() OVER (PARTITION BY GBankAllocInfCheckID ORDER BY GBankAllocInfAmount DESC) AS rk
		from GBAlloc 
		left outer join CTE_All_AP_Invs on CTE_All_AP_Invs.[Accounts Payable Identifier]=GBankAllocInfCheckID
	
)t WHERE t.rk=1 --AND GBankAllocInfCheckID='4567'
)
, CTE_AP_Pymnt_B4Cutoff AS
(
SELECT DISTINCT APInv.APInvoiceID AS [Accounts Payable Identifier]
, SUM(CONVERT(Decimal(18,2),ISNULL(GBRcptA.GBankARRcptAllocAmount,0))) AS Payment_Amount_B4CutOff
FROM APInv 
INNER JOIN GBRcptA ON GBRcptA.GBankARRcptAllocInvID = APInv.APInvoiceID
WHERE 0=0
AND APInv.APInvoiceStatus=0
AND CONVERT(Decimal(18,2),ISNULL(APInv.APInvoiceTotBasePST,0)) + CONVERT(Decimal(18,2),ISNULL(APInv.APInvoiceTotGST,0)) - CONVERT(Decimal(18,2),ISNULL(APInv.APInvoiceTotDisc,0)) <> CONVERT(Decimal(18,2),0)
AND GBRcptA.GBankARRcptAllocStatus=0 
AND GBRcptA.GBankARRcptAllocDate<=20251231
GROUP BY APInv.APInvoiceID
)

, CTE_AP_Out_Invs AS
(
SELECT AAPInvs.[Accounts Payable Identifier]
,  LTRIM(RTRIM(Matter.MatterNum_Per_LOC)) AS [MatterFile#]
, AAPInvs.APInvoiceEntryDate AS [Bill Date]
, AAPInvs.APInvoiceDueDate AS [Due Date]
, CONVERT(NVARCHAR(MAX),ISNULL(LTRIM(RTRIM(GLAcct.GLAccountNickName)),'')) AS [Firm Expense COA#]
, (CASE WHEN GBAlloc.GBankAllocInfCheckID IS NOT NULL THEN GLAcct.GLAccountAcctName ELSE '' END) AS [Firm Expense COA Description]
, '' AS [Firm Expense Description]
, LTRIM(RTRIM(AAPInvs.APInvoiceInvNumr)) AS [Reference #]
, LTRIM(RTRIM(APVendLi.APVendorListSortName)) AS [Payee]
, LTRIM(RTRIM(AAPInvs.APInvoiceExpl)) AS [Memo]
, '' AS [Memo2]
, CONVERT(Decimal(18,2),AAPInvs.[Bill Amount]) AS [Bill Amount]
--, CONVERT(Decimal(18,2),AAPInvs.[Tax1 Amount]) AS [Tax1 Amount]
, ISNULL(CONVERT(Decimal(18,2),CTE_AP_Tax.[Tax1 Amount]),0) AS [Tax1 Amount]
, 0.00 AS [Tax2 Amount]
, CONVERT(Decimal(18,2),AAPInvs.[Total Bill Amount]) AS [Total Bill Amount]
, CONVERT(Decimal(18,2),ISNULL(GBAlloc.GBankAllocInfAmount,0)) AS COA_Alloc_Amount
, CONVERT(Decimal(18,2),ISNULL(PymntB4CO.Payment_Amount_B4CutOff,0)) AS Payment_Amount_B4CutOff
, GBankAllocInfAllocID AS [Entry#]
, (CONVERT(Decimal(18,2),ISNULL(GBAlloc.GBankAllocInfAmount,0))+ISNULL(CONVERT(Decimal(18,2),CTE_AP_Tax.[Tax1 Amount]),0))-CONVERT(Decimal(18,2),ISNULL(PymntB4CO.Payment_Amount_B4CutOff,0)) AS [Total Outstanding]
, EXPNSE.[Expense-Key] as [Hard Cost Identifier1]
, EXPNSE.[Matter File#] as [Matter File#]
, EXPNSE.[Matter ID] AS [Matter-Key]
, EXPNSE.[Client Name] as [ClientInfoSortName]
, EXPNSE.[Matter Name] as [Matter Name]
, EXPNSE.[Matter Status] as [Matter Status]
, EXPNSE.[Timekeeper-Name] as [Timekeeper-Name]
, EXPNSE.[Billing-Type] as [Billing-Type]
, EXPNSE.[Date] as [Expense Date]
, EXPNSE.Quantity as [Quantity]
, EXPNSE.Price as [Price]
, EXPNSE.Amount as [Expense Amount]
, EXPNSE.[Tax1-Rate] as [Tax1-Rate]
, 0 as [Tax2-Rate]
, EXPNSE.[ExpenseCode] as [ExpenseCode]
, EXPNSE.[Expense-Name] as [Expense-Name]
, EXPNSE.[Description] as [Description]
, EXPNSE.[Notes] AS [Notes]
, EXPNSE.[Taxable/Non-Taxable] AS [Taxable/Non-Taxable]
FROM CTE_All_AP_Invs AS AAPInvs
LEFT OUTER JOIN CTE_AP_Pymnt_B4Cutoff AS PymntB4CO ON AAPInvs.[Accounts Payable Identifier] = PymntB4CO.[Accounts Payable Identifier]
LEFT OUTER JOIN GBAlloc ON GBAlloc.GBankAllocInfCheckID = AAPInvs.[Accounts Payable Identifier]
LEFT OUTER JOIN CTE_AP_Tax ON CTE_AP_Tax.GBankAllocInfCheckID=AAPInvs.[Accounts Payable Identifier] AND CTE_AP_Tax.GBankAllocInfAmount=GBAlloc.GBankAllocInfAmount
LEFT OUTER JOIN GLAcct ON GLAcct.GLAcctID = GBAlloc.GBankAllocInfGLID
LEFT OUTER JOIN APVendLi ON APVendLi.APVendorListID = AAPInvs.APInvoiceVendorID
LEFT OUTER JOIN [02_Matter] AS Matter ON Matter.MatterID = GBAlloc.MatterID
LEFT OUTER JOIN [dbo].[16_All_EXP_verify] AS EXPNSE ON EXPNSE.[Expense-Key]=GBankAllocInfAllocID
WHERE AAPInvs.[Total Bill Amount] - ISNULL(PymntB4CO.Payment_Amount_B4CutOff,0) <> CONVERT(Decimal(18,2),0)
AND GBAlloc.GBankAllocInfStatus=0
AND CONVERT(Decimal(18,2),ISNULL(GBAlloc.GBankAllocInfAmount,0)) <> CONVERT(Decimal(18,2),AAPInvs.[Tax1 Amount])
)

SELECT * FROM CTE_AP_Out_Invs


GO


IF object_ID(N'[dbo].[0022_tabs_Notes]') IS NOT NULL 
           DROP VIEW [dbo].[0022_tabs_Notes]
GO
-- ============================================================================
-- 22. dbo.[0022_tabs_Notes]
-- ============================================================================
CREATE   VIEW dbo.[0022_tabs_Notes] AS
WITH NotesCTE AS (
    SELECT 
        ROW_NUMBER() OVER (ORDER BY m.[Matter-Key (Do not change)])       AS SourceID,
        REPLACE(ISNULL(m.[Matter File #], ''), '-', '.')                  AS CLIENT_ID,
        '1'                                                               AS RECORD_TYPE,
        LEFT(LTRIM(RTRIM(ISNULL(m.Notes, ''))), 255)                      AS [DESC]
    FROM dbo.[02_Matter] m
    WHERE LEN(LTRIM(RTRIM(ISNULL(m.Notes, '')))) > 0
)
SELECT * FROM NotesCTE;

GO


IF object_ID(N'[dbo].[22_Static_AP_Payment_After_CutOff]') IS NOT NULL 
           DROP VIEW [dbo].[22_Static_AP_Payment_After_CutOff]
GO


CREATE     VIEW [dbo].[22_Static_AP_Payment_After_CutOff]
AS
WITH CTE_AP_Pymnt_AfterCutoff AS
(
SELECT DISTINCT GBRcptA.GBankARRcptAllocInvID AS [Accounts Payable Identifier]
, GBComm.GBankCommInfDate AS Payment_Date
, COA.GLAccountAcctName AS COA
, (CASE WHEN GBComm.GBankCommInfCashOrCheck=1 THEN 'Cheque' END) AS [Payment Method]
, GBComm.GBankCommInfCheck AS [Reference#]
, GBComm.GBankCommInfPaidTo AS PaidTo
, GBAlloc.GBankAllocInfExplanation AS [Description]
, GBAlloc.GBankAllocInfAmount AS Total_Amount
, GBComm.GBankCommInfID AS [Entry#]
--, GBAlloc.tbl_PK_id
FROM GBRcptA 
INNER JOIN APInv ON GBRcptA.GBankARRcptAllocInvID = APInv.APInvoiceID
INNER JOIN GBAlloc ON GBRcptA.GBankARRcptAllocInvID = GBAlloc.GBankAllocInfCheckID
INNER JOIN GBComm ON GBComm.GBankCommInfID = GBRcptA.GBankARRcptAllocCheckID
LEFT OUTER JOIN GLAcct AS COA ON COA.GLAcctID = GBAlloc.GBankAllocInfGLID
LEFT OUTER JOIN APVendLi ON APVendLi.APVendorListID = APInv.APInvoiceVendorID
WHERE GBRcptA.GBankARRcptAllocStatus=0 
AND GBComm.GBankCommInfStatus=0
AND GBAlloc.GBankAllocInfStatus=0
AND CONVERT(Decimal(18,2),GBRcptA.GBankARRcptAllocAmount)<>CONVERT(Decimal(18,2),0)
AND GBRcptA.GBankARRcptAllocDate>20251231
)

SELECT PymntAfterCO.[Accounts Payable Identifier]
, ISNULL(PymntAfterCO.Payment_Date,'') AS Payment_Date
, ISNULL(PymntAfterCO.COA,'') AS COA
, ISNULL(PymntAfterCO.[Payment Method],'') AS [Payment Method]
, ISNULL(PymntAfterCO.[Reference#],'') AS [Reference#]
, ISNULL(PymntAfterCO.PaidTo,'') AS PaidTo
, ISNULL(PymntAfterCO.[Description],'') AS [Description]
, CONVERT(Decimal(18,2),ISNULL(PymntAfterCO.Total_Amount,0)) AS Payment_Amount
, ISNULL(PymntAfterCO.Entry#,'') AS Entry#
--, PymntAfterCO.tbl_PK_id
FROM CTE_AP_Pymnt_AfterCutoff AS PymntAfterCO

GO


IF object_ID(N'[dbo].[0023_tabs_CMjrnl]') IS NOT NULL 
           DROP VIEW [dbo].[0023_tabs_CMjrnl]
GO

-- ============================================================================
-- 23. dbo.[0023_tabs_CMjrnl]
-- ============================================================================
CREATE   VIEW dbo.[0023_tabs_CMjrnl] AS
WITH JournalCTE AS (
    SELECT 
        ROW_NUMBER() OVER (ORDER BY p.Entry_Number)                     AS SourceID,
        'N'                                                             AS Record_Type,
        CASE 
            WHEN LEN(CAST(p.[Date] AS VARCHAR(20))) = 8 AND ISNUMERIC(CAST(p.[Date] AS VARCHAR(20))) = 1
            THEN STUFF(STUFF(CAST(p.[Date] AS VARCHAR(20)), 5, 0, '-'), 8, 0, '-')
            ELSE ISNULL(CAST(p.[Date] AS VARCHAR(50)), '')
        END                                                             AS [Date],
        REPLACE(p.Matter_Number, '-', '.')                              AS CLIENT_ID,
        LEFT(ISNULL(p.[Description], 'GL Journal'), 50)                  AS [Subject],
        LEFT(LTRIM(RTRIM(ISNULL(p.[Description], ''))), 4096)           AS [Desc]
    FROM dbo.[39_All_Invoice_Payment_Allocation] p
)
SELECT * FROM JournalCTE;

GO


IF object_ID(N'[dbo].[40_FDRC_All_InvoiceBreakdown-2011-2015]') IS NOT NULL 
           DROP VIEW [dbo].[40_FDRC_All_InvoiceBreakdown-2011-2015]
GO
CREATE     VIEW [dbo].[40_FDRC_All_InvoiceBreakdown-2011-2015]
AS  
WITH CTE_SingleLine_Item_Count AS  
    (  
    SELECT 'T' AS EntryType, TimeEnt.TimeEntryInvID AS InvoiceID, COUNT(TimeEnt.EntryID) AS Total_Records, SUM(CASE WHEN TranIDX.TranIndexEntryType IN (301,400,302,401) THEN 1 ELSE 0 END) AS Tax_Records  
    FROM TimeEnt  
    INNER JOIN TranIDX ON dbo.TimeEnt.EntryID = TranIDX.TranIndexSequenceID  
    WHERE 0=0  
    AND dbo.TranIDX.TranIndexStatus = 0  
    AND TimeEnt.TimeEntryInvID<>0  
    AND TranIDX.TranIndexEntryType IN (1,2,3,200,300,301,400,302,401,998,999,801,803)  
    --AND TimeEnt.EntryID NOT IN (SELECT EntryID FROM CTE_Tax_WO_Invs_4SLI)  
    GROUP BY TimeEnt.TimeEntryInvID  
  
    UNION ALL  
  
    SELECT 'E' AS EntryType, GBAlloc.GBankAllocInfInvID AS InvoiceID, COUNT(GBAlloc.GBankAllocInfAllocID) AS Total_Records, SUM(CASE WHEN GBankAllocInfEntryType IN (1700,1701,1803,1801,1802) THEN 1 ELSE 0 END) AS Tax_Records  
    FROM GBAlloc  
    WHERE 0=0  
    AND GBankAllocInfStatus=0  
    AND GBankAllocInfInvNumber<>0  
    AND GBankAllocInfEntryType IN (1400,1600,1650,6500,2000,2001,2002,1700,1701,1898,1899,1803,1801,1802)  
    GROUP BY GBAlloc.GBankAllocInfInvID  
    )  
, CTE_SingleLine_Item_Invoices AS  
    (  
        SELECT *   
        FROM CTE_SingleLine_Item_Count  
        WHERE Total_Records=Tax_Records  
    )  
, CTE_AfterCutoff_WO_Entries AS
    (
        SELECT DISTINCT TimeEnt.EntryID --, 'T' AS EntryType
        FROM TimeEnt  
        INNER JOIN TranIDX ON dbo.TimeEnt.EntryID = TranIDX.TranIndexSequenceID  
        INNER JOIN MattInf ON TimeEnt.MatterID = MattInf.MatterID  
        INNER JOIN ARInv ON TimeEnt.TimeEntryInvID = ARInv.InvoiceID  
  
        WHERE 0=0  
        AND dbo.TranIDX.TranIndexStatus = 0  
        AND TimeEnt.TimeEntryInvID<>0 
        AND TranIDX.TranIndexEntryType IN (801,803,998,999)
        AND TimeEnt.TimeEntryDate>CONCAT(YEAR(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1)), RIGHT(CONCAT('00',MONTH(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1))),2), RIGHT(CONCAT('00',DAY(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1))),2))
    )
  
SELECT TimeEnt.MatterID AS [Matter-Key]
, LTRIM(RTRIM(MattInf.MatterInfoMatterNum)) AS [Matter File#]  
, ISNULL(ARInv.ARInvoiceDate,TimeEnt.TimeEntryInvDate) AS [Invoice Date]  
, LTRIM(RTRIM(TimeEnt.TimeEntryInvNumber)) AS [Invoice#]  
, TimeEnt.TimeEntryInvID AS [Invoice Identifier]  
, '' AS [Client Name]  
, '' AS [Matter Name]  
, '' AS [Matter Status]  
, LTRIM(RTRIM(LawInf.LawInfLawyerName)) AS [Time Keeper]  
, (CASE WHEN TranIDX.TranIndexEntryType IN (1,2,3,200,300) OR ISNULL(SLI_Invs.InvoiceID,0)>0 THEN 'Time'   
    WHEN TranIDX.TranIndexEntryType IN (301,400) THEN 'Time GST'  
    WHEN TranIDX.TranIndexEntryType IN (302,401) THEN 'Time STax'  
    WHEN TranIDX.TranIndexEntryType IN (998,999) THEN 'Time Writeoff'  
    WHEN TranIDX.TranIndexEntryType=803 THEN 'Time GST Writeoff'  
    WHEN TranIDX.TranIndexEntryType=801 THEN 'Time STax Writeoff'  
END) AS [Entry Type]  
, TimeEnt.EntryID AS [Transaction Identifier]  
, '' AS [Rate-Type]  
, TimeEnt.TimeEntryDate AS [Entry Date]  
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesNickname)), N'') AS [ActivityCode]  
, ISNULL(LTRIM(RTRIM(dbo.TaskList.TaskListNickName)), N'') AS [Task Code/Expense Code]  
, '' AS [Task Name/Expense Name]  
, LTRIM(RTRIM(CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(TimeEnt.TimeEntryExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),TimeEnt.TimeEntryExplanation)) ELSE ISNULL(TimeEnt.TimeEntryExplanation, ActCode.ActivityCodesName) END)) AS [Description]  
, '' AS [Notes]  
, CONVERT(DECIMAL(18, 2),CASE WHEN --(TaskList.TaskListCategory = 1) AND --commented to get the Hours/Quantity values
            (LEN(TimeEnt.TimeEntryActualHours) <> 10) THEN CAST(TimeEnt.TimeEntryActualHours / 3600.0 AS decimal(18, 6)) ELSE 0 END) AS [Hours/Quantity]  
, CONVERT(DECIMAL(18, 2),TimeEnt.TimeEntryActualRate) AS [Rate/Price]  
, '' AS [Billing-Type]  
, (CASE WHEN TranIDX.TranIndexEntryType IN (1,2,3,200,300,998,999) OR ISNULL(SLI_Invs.InvoiceID,0)>0 THEN CONVERT(DECIMAL(18,2),TimeEnt.TimeEntryAmount) ELSE 0 END) AS [Fees Owed]
, 0 AS [Cost Owed]
, 0 AS [Finance Charge]
, (CASE WHEN TranIDX.TranIndexEntryType IN (301,400,803) THEN CONVERT(DECIMAL(18,2),TimeEnt.TimeEntryAmount) ELSE 0 END) AS [Fee Tax1]
, 0 AS [Cost Tax1]
, (CASE WHEN TranIDX.TranIndexEntryType IN (302,401,801) THEN CONVERT(DECIMAL(18,2),TimeEnt.TimeEntryAmount) ELSE 0 END) AS [Fee Tax2]
, 0 AS [Cost Tax2]
, CONVERT(DECIMAL(18,2),TimeEnt.TimeEntryAmount) AS [AR Balance]  
, '' AS [Comment for Analyst]  
, '' AS [Hard/Soft]  
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesName)), N'') AS [ActivityCodesName]  
, ISNULL(LTRIM(RTRIM(dbo.TaskList.TaskListName)), N'') AS [TaskListName]  
, CONVERT(NVARCHAR(500),'') AS [Type_Of_TransactionLevy]  
, ARInv.ARInvoiceInvNumber AS [Original Invoice#]
, IBA.Batch_Number  
  
FROM TimeEnt  
INNER JOIN TranIDX ON dbo.TimeEnt.EntryID = TranIDX.TranIndexSequenceID  
INNER JOIN MattInf ON TimeEnt.MatterID = MattInf.MatterID  
INNER JOIN ARInv ON TimeEnt.TimeEntryInvID = ARInv.InvoiceID  
LEFT OUTER JOIN LawInf ON LawInf.LawyerID = TimeEnt.LawyerID  
LEFT OUTER JOIN ActCode ON TimeEnt.TimeEntryActivity = ActCode.ActivityCodesID  
LEFT OUTER JOIN TaskList ON TimeEnt.AreaOfLawID = TaskList.TaskListID AND TaskList.TaskListCategory=1 AND TaskListNickName<>'BW'
INNER JOIN Zzzz_vView_Invoice_Batch_Assigned AS IBA ON IBA.Invoice_ID = ARInv.InvoiceID  
LEFT OUTER JOIN CTE_SingleLine_Item_Invoices AS SLI_Invs ON SLI_Invs.InvoiceID = TimeEnt.TimeEntryInvID AND SLI_Invs.EntryType='T'  
  
WHERE 0=0  
AND dbo.TranIDX.TranIndexStatus = 0  
AND TimeEnt.TimeEntryInvID<>0  
AND TranIDX.TranIndexEntryType IN (1,2,3,200,300,301,400,302,401,998,999,801,803)  
--AND TimeEnt.EntryID NOT IN (SELECT EntryID FROM CTE_Tax_WO_Invs)
AND TimeEnt.EntryID NOT IN (SELECT EntryID FROM CTE_AfterCutoff_WO_Entries)
AND (ISNULL(ARInv.ARInvoiceDate, TimeEnt.TimeEntryInvDate) / 10000) IN (2011, 2012, 2013, 2014, 2015)
  
UNION ALL  
  
SELECT GBAlloc.MatterID AS [Matter-Key]
, LTRIM(RTRIM(MattInf.MatterInfoMatterNum)) AS [Matter File#]  
, ISNULL(ARInv.ARInvoiceDate,GBAlloc.GBankAllocInfInvDate) AS [Invoice Date]  
, LTRIM(RTRIM(GBAlloc.GBankAllocInfInvNumber)) AS [Invoice#]  
, GBAlloc.GBankAllocInfInvID AS [Invoice Identifier]  
, '' AS [Client Name]  
, '' AS [Matter Name]  
, '' AS [Matter Status]  
, '' AS [Time Keeper]  
, (CASE WHEN GBankAllocInfEntryType IN (1400,1600,1650,6500,2000,2001) OR ISNULL(SLI_Invs.InvoiceID,0)>0 THEN 'Expense' --- 2000,2001 are For Transaction Levy Records  
    WHEN GBankAllocInfEntryType=1700 THEN 'Expense GST'   
    WHEN GBankAllocInfEntryType=1701 THEN 'Expense STax'   
    WHEN GBankAllocInfEntryType IN (1898,1899) THEN 'Expense Writeoff'  
    WHEN GBankAllocInfEntryType=1803 THEN 'Expense GST Writeoff'   
    WHEN GBankAllocInfEntryType IN (1801,1802) THEN 'Expense STax Writeoff'   
    WHEN GBankAllocInfEntryType=2002 THEN 'Expense Admin Fee' END  
  ) AS [Entry Type]  
, GBAlloc.GBankAllocInfAllocID AS [Transaction Identifier]  
, '' AS [Rate-Type]  
, TranIDX.TranIndexDate AS [Entry Date]  
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesNickname)), N'') AS [ActivityCode]  
, '' AS [Task Code/Expense Code]  
, '' AS [Task Name/Expense Name]  
, LTRIM(RTRIM(CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(GBAlloc.GBankAllocInfExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),GBAlloc.GBankAllocInfExplanation)) ELSE ISNULL(GBAlloc.GBankAllocInfExplanation, ActCode.ActivityCodesName) END)) AS [Description]  
, '' AS [Notes]  
, CONVERT(DECIMAL(18,2),CASE WHEN (GBAlloc.GBankAllocInfQuantity = 0) THEN 1 ELSE GBAlloc.GBankAllocInfQuantity END) AS [Hours/Quantity]  
, CONVERT(DECIMAL(18,2),CASE WHEN (GBAlloc.GBankAllocInfRate = 0) THEN GBAlloc.GBankAllocInfAmount ELSE GBAlloc.GBankAllocInfRate END) AS [Rate/Price]  
, '' AS [Billing-Type]  
, 0 AS [Fees Owed]
, (CASE WHEN GBankAllocInfEntryType IN (1400,1600,1650,6500,2000,2001,1898,1899) OR ISNULL(SLI_Invs.InvoiceID,0)>0 THEN CONVERT(DECIMAL(18,2),GBAlloc.GBankAllocInfAmount) ELSE 0 END) AS [Cost Owed]
, 0 AS [Finance Charge]
, 0 AS [Fee Tax1]
, (CASE WHEN ISNULL(SLI_Invs.InvoiceID,0)>0 THEN 0 ELSE (CASE WHEN GBankAllocInfEntryType IN (1700,1803)  THEN CONVERT(DECIMAL(18,2),GBAlloc.GBankAllocInfAmount) ELSE 0 END) END) AS [Cost Tax1]
, 0 AS [Fee Tax2]
, (CASE WHEN ISNULL(SLI_Invs.InvoiceID,0)>0 THEN 0 ELSE (CASE WHEN GBankAllocInfEntryType IN (1701,1801,1802) THEN CONVERT(DECIMAL(18,2),GBAlloc.GBankAllocInfAmount) ELSE 0 END) END) AS [Cost Tax2]
, CONVERT(DECIMAL(18,2),GBAlloc.GBankAllocInfAmount) AS [AR Balance]  
, '' AS [Comment for Analyst]  
, CASE WHEN (GBankAllocInfEntryType = 1600) THEN 'Soft' ELSE 'Hard' END AS [Hard/Soft]  
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesName)), N'') AS [ActivityCodesName]  
, '' AS [TaskListName]  
, CONVERT(NVARCHAR(500),ISNULL((CASE WHEN GBankAllocInfEntryType=2000 THEN 'Real Estate' WHEN GBankAllocInfEntryType=2001 THEN 'Civil Litigation' END),'')) AS [Type_Of_TransactionLevy]  
, ARInv.ARInvoiceInvNumber AS [Original Invoice#]
, IBA.Batch_Number  
  
FROM GBAlloc  
INNER JOIN dbo.TranIDX ON dbo.TranIDX.TranIndexSequenceID = dbo.GBAlloc.GBankAllocInfAllocID  
INNER JOIN MattInf ON GBAlloc.MatterID = MattInf.MatterID  
INNER JOIN ARInv ON GBAlloc.GBankAllocInfInvID = ARInv.InvoiceID  
LEFT OUTER JOIN ActCode ON GBAlloc.GBankAllocInfActivityID = ActCode.ActivityCodesID  
INNER JOIN Zzzz_vView_Invoice_Batch_Assigned AS IBA ON IBA.Invoice_ID = ARInv.InvoiceID  
LEFT OUTER JOIN CTE_SingleLine_Item_Invoices AS SLI_Invs ON SLI_Invs.InvoiceID = GBAlloc.GBankAllocInfInvID AND SLI_Invs.EntryType='E'  
  
WHERE 0=0  
AND GBankAllocInfStatus=0  
AND GBankAllocInfInvNumber<>0  
--AND GBankAllocInfEntryType IN (1400,1600,1650,6500,2000,2001,2002,1700,1701,1898,1899,1803,1801,1802)
AND GBankAllocInfEntryType IN (1400,1600,1650,6500,2000,2001,2002,1700,1701)  
AND (ISNULL(ARInv.ARInvoiceDate,GBAlloc.GBankAllocInfInvDate) / 10000) IN (2011, 2012, 2013, 2014, 2015)


GO


IF object_ID(N'[dbo].[23_AP_Purchase_Journal]') IS NOT NULL 
           DROP VIEW [dbo].[23_AP_Purchase_Journal]
GO

CREATE   VIEW [dbo].[23_AP_Purchase_Journal]
AS
SELECT I.APInvoiceVendorID AS [Vendor_#] 
, LTRIM(RTRIM(V.APVendorListSortName)) AS Vendor
, '' AS [Acct#]
, LTRIM(RTRIM(V.APVendorListNotes)) AS [Notes]
, I.APInvoiceEntryDate AS [Entered]
, I.APInvoiceDueDate AS [Due]
, LTRIM(RTRIM(I.APInvoiceInvNumr)) AS [Reference]
, LTRIM(RTRIM(I.APInvoiceExpl)) AS [Explanation]
, I.APInvoiceID AS [Entry_#]
, (CASE WHEN LTRIM(RTRIM(M.MatterInfoMatterNum)) LIKE '%[__]%' THEN left(M.MatterInfoMatterNum, charindex('_', M.MatterInfoMatterNum) - 1)
		WHEN LTRIM(RTRIM(M.MatterInfoMatterNum)) LIKE '% %' THEN left(M.MatterInfoMatterNum, charindex(' ', M.MatterInfoMatterNum) - 1)
		ELSE LTRIM(RTRIM(M.MatterInfoMatterNum)) END) AS [Matter_#]
, LTRIM(RTRIM(M.MatterInfoFileDesc)) AS [Name]
, LTRIM(RTRIM(GL.GLAccountNickName)) AS [G/L]
, LTRIM(RTRIM(GL.GLAccountAcctName)) AS [Acct]
, (CASE WHEN I.APInvoiceGSTCat = Allc.GBankAllocInfGSTCat THEN 'Y' ELSE 'N' END) AS [GST]
, CONVERT(DECIMAL(18,2),ISNULL(Allc.GBankAllocInfAmount,0)) AS [Amount]
, CONVERT(DECIMAL(18,2),ISNULL(I.APInvoiceTotBasePST,0) + ISNULL(I.APInvoiceTotGST,0)) AS [Inv_Total]

FROM APInv AS I
LEFT OUTER JOIN APVendLi AS V ON I.APInvoiceVendorID = V.APVendorListID
LEFT OUTER JOIN GBAlloc AS Allc ON Allc.GBankAllocInfCheckID = I.APInvoiceID
LEFT OUTER JOIN GLAcct AS GL ON GL.GLAcctID = Allc.GBankAllocInfGLID
LEFT OUTER JOIN MattInf AS M ON Allc.MatterID = M.MatterID

WHERE I.APInvoiceStatus<>2

GO


IF object_ID(N'[dbo].[0024_tabs_StatementDetail]') IS NOT NULL 
           DROP VIEW [dbo].[0024_tabs_StatementDetail]
GO

-- ============================================================================
-- 24. dbo.[0024_tabs_StatementDetail]
-- ============================================================================
CREATE   VIEW dbo.[0024_tabs_StatementDetail] AS
WITH StatementDetailCTE AS (
    SELECT
        ROW_NUMBER() OVER (ORDER BY b.[Invoice#], b.[MatterNumberOrig]) AS SourceID,
        b.[Invoice#]                                                    AS INVOICE,
        REPLACE(ISNULL(b.MatterNumberOrig, b.[MatterFile#]), '-', '.')  AS CLIENT_ID,
        CASE 
            WHEN LEN(CAST(b.InvoiceDate AS VARCHAR(20))) = 8 AND ISNUMERIC(CAST(b.InvoiceDate AS VARCHAR(20))) = 1
            THEN STUFF(STUFF(CAST(b.InvoiceDate AS VARCHAR(20)), 5, 0, '-'), 8, 0, '-')
            ELSE ISNULL(CAST(b.InvoiceDate AS VARCHAR(50)), '')
        END                                                            AS INVOICE_DATE,
        ISNULL(b.[Type], '')                                           AS DETAIL_TYPE,
        CAST(ISNULL(b.Amount, 0) AS DECIMAL(18,2))                      AS BILLED_AMOUNT,
        LEFT(ISNULL(b.Description, ''), 1024)                           AS DESCRIPTION
    FROM dbo.[37_All_InvoiceBreakdown] b
    WHERE b.[Invoice#] IS NOT NULL
)
SELECT * FROM StatementDetailCTE;

GO


IF object_ID(N'[dbo].[40_FDRC_All_InvoiceBreakdown-2016-2020]') IS NOT NULL 
           DROP VIEW [dbo].[40_FDRC_All_InvoiceBreakdown-2016-2020]
GO
CREATE     VIEW [dbo].[40_FDRC_All_InvoiceBreakdown-2016-2020]
AS  
WITH CTE_SingleLine_Item_Count AS  
    (  
    SELECT 'T' AS EntryType, TimeEnt.TimeEntryInvID AS InvoiceID, COUNT(TimeEnt.EntryID) AS Total_Records, SUM(CASE WHEN TranIDX.TranIndexEntryType IN (301,400,302,401) THEN 1 ELSE 0 END) AS Tax_Records  
    FROM TimeEnt  
    INNER JOIN TranIDX ON dbo.TimeEnt.EntryID = TranIDX.TranIndexSequenceID  
    WHERE 0=0  
    AND dbo.TranIDX.TranIndexStatus = 0  
    AND TimeEnt.TimeEntryInvID<>0  
    AND TranIDX.TranIndexEntryType IN (1,2,3,200,300,301,400,302,401,998,999,801,803)  
    --AND TimeEnt.EntryID NOT IN (SELECT EntryID FROM CTE_Tax_WO_Invs_4SLI)  
    GROUP BY TimeEnt.TimeEntryInvID  
  
    UNION ALL  
  
    SELECT 'E' AS EntryType, GBAlloc.GBankAllocInfInvID AS InvoiceID, COUNT(GBAlloc.GBankAllocInfAllocID) AS Total_Records, SUM(CASE WHEN GBankAllocInfEntryType IN (1700,1701,1803,1801,1802) THEN 1 ELSE 0 END) AS Tax_Records  
    FROM GBAlloc  
    WHERE 0=0  
    AND GBankAllocInfStatus=0  
    AND GBankAllocInfInvNumber<>0  
    AND GBankAllocInfEntryType IN (1400,1600,1650,6500,2000,2001,2002,1700,1701,1898,1899,1803,1801,1802)  
    GROUP BY GBAlloc.GBankAllocInfInvID  
    )  
, CTE_SingleLine_Item_Invoices AS  
    (  
        SELECT *   
        FROM CTE_SingleLine_Item_Count  
        WHERE Total_Records=Tax_Records  
    )  
, CTE_AfterCutoff_WO_Entries AS
    (
        SELECT DISTINCT TimeEnt.EntryID --, 'T' AS EntryType
        FROM TimeEnt  
        INNER JOIN TranIDX ON dbo.TimeEnt.EntryID = TranIDX.TranIndexSequenceID  
        INNER JOIN MattInf ON TimeEnt.MatterID = MattInf.MatterID  
        INNER JOIN ARInv ON TimeEnt.TimeEntryInvID = ARInv.InvoiceID  
  
        WHERE 0=0  
        AND dbo.TranIDX.TranIndexStatus = 0  
        AND TimeEnt.TimeEntryInvID<>0 
        AND TranIDX.TranIndexEntryType IN (801,803,998,999)
        AND TimeEnt.TimeEntryDate>CONCAT(YEAR(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1)), RIGHT(CONCAT('00',MONTH(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1))),2), RIGHT(CONCAT('00',DAY(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1))),2))
    )
  
SELECT TimeEnt.MatterID AS [Matter-Key]
, LTRIM(RTRIM(MattInf.MatterInfoMatterNum)) AS [Matter File#]  
, ISNULL(ARInv.ARInvoiceDate,TimeEnt.TimeEntryInvDate) AS [Invoice Date]  
, LTRIM(RTRIM(TimeEnt.TimeEntryInvNumber)) AS [Invoice#]  
, TimeEnt.TimeEntryInvID AS [Invoice Identifier]  
, '' AS [Client Name]  
, '' AS [Matter Name]  
, '' AS [Matter Status]  
, LTRIM(RTRIM(LawInf.LawInfLawyerName)) AS [Time Keeper]  
, (CASE WHEN TranIDX.TranIndexEntryType IN (1,2,3,200,300) OR ISNULL(SLI_Invs.InvoiceID,0)>0 THEN 'Time'   
    WHEN TranIDX.TranIndexEntryType IN (301,400) THEN 'Time GST'  
    WHEN TranIDX.TranIndexEntryType IN (302,401) THEN 'Time STax'  
    WHEN TranIDX.TranIndexEntryType IN (998,999) THEN 'Time Writeoff'  
    WHEN TranIDX.TranIndexEntryType=803 THEN 'Time GST Writeoff'  
    WHEN TranIDX.TranIndexEntryType=801 THEN 'Time STax Writeoff'  
END) AS [Entry Type]  
, TimeEnt.EntryID AS [Transaction Identifier]  
, '' AS [Rate-Type]  
, TimeEnt.TimeEntryDate AS [Entry Date]  
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesNickname)), N'') AS [ActivityCode]  
, ISNULL(LTRIM(RTRIM(dbo.TaskList.TaskListNickName)), N'') AS [Task Code/Expense Code]  
, '' AS [Task Name/Expense Name]  
, LTRIM(RTRIM(CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(TimeEnt.TimeEntryExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),TimeEnt.TimeEntryExplanation)) ELSE ISNULL(TimeEnt.TimeEntryExplanation, ActCode.ActivityCodesName) END)) AS [Description]  
, '' AS [Notes]  
, CONVERT(DECIMAL(18, 2),CASE WHEN --(TaskList.TaskListCategory = 1) AND --commented to get the Hours/Quantity values
            (LEN(TimeEnt.TimeEntryActualHours) <> 10) THEN CAST(TimeEnt.TimeEntryActualHours / 3600.0 AS decimal(18, 6)) ELSE 0 END) AS [Hours/Quantity]  
, CONVERT(DECIMAL(18, 2),TimeEnt.TimeEntryActualRate) AS [Rate/Price]  
, '' AS [Billing-Type]  
, (CASE WHEN TranIDX.TranIndexEntryType IN (1,2,3,200,300,998,999) OR ISNULL(SLI_Invs.InvoiceID,0)>0 THEN CONVERT(DECIMAL(18,2),TimeEnt.TimeEntryAmount) ELSE 0 END) AS [Fees Owed]
, 0 AS [Cost Owed]
, 0 AS [Finance Charge]
, (CASE WHEN TranIDX.TranIndexEntryType IN (301,400,803) THEN CONVERT(DECIMAL(18,2),TimeEnt.TimeEntryAmount) ELSE 0 END) AS [Fee Tax1]
, 0 AS [Cost Tax1]
, (CASE WHEN TranIDX.TranIndexEntryType IN (302,401,801) THEN CONVERT(DECIMAL(18,2),TimeEnt.TimeEntryAmount) ELSE 0 END) AS [Fee Tax2]
, 0 AS [Cost Tax2]
, CONVERT(DECIMAL(18,2),TimeEnt.TimeEntryAmount) AS [AR Balance]  
, '' AS [Comment for Analyst]  
, '' AS [Hard/Soft]  
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesName)), N'') AS [ActivityCodesName]  
, ISNULL(LTRIM(RTRIM(dbo.TaskList.TaskListName)), N'') AS [TaskListName]  
, CONVERT(NVARCHAR(500),'') AS [Type_Of_TransactionLevy]  
, ARInv.ARInvoiceInvNumber AS [Original Invoice#]
, IBA.Batch_Number  
  
FROM TimeEnt  
INNER JOIN TranIDX ON dbo.TimeEnt.EntryID = TranIDX.TranIndexSequenceID  
INNER JOIN MattInf ON TimeEnt.MatterID = MattInf.MatterID  
INNER JOIN ARInv ON TimeEnt.TimeEntryInvID = ARInv.InvoiceID  
LEFT OUTER JOIN LawInf ON LawInf.LawyerID = TimeEnt.LawyerID  
LEFT OUTER JOIN ActCode ON TimeEnt.TimeEntryActivity = ActCode.ActivityCodesID  
LEFT OUTER JOIN TaskList ON TimeEnt.AreaOfLawID = TaskList.TaskListID AND TaskList.TaskListCategory=1 AND TaskListNickName<>'BW'
INNER JOIN Zzzz_vView_Invoice_Batch_Assigned AS IBA ON IBA.Invoice_ID = ARInv.InvoiceID  
LEFT OUTER JOIN CTE_SingleLine_Item_Invoices AS SLI_Invs ON SLI_Invs.InvoiceID = TimeEnt.TimeEntryInvID AND SLI_Invs.EntryType='T'  
  
WHERE 0=0  
AND dbo.TranIDX.TranIndexStatus = 0  
AND TimeEnt.TimeEntryInvID<>0  
AND TranIDX.TranIndexEntryType IN (1,2,3,200,300,301,400,302,401,998,999,801,803)  
--AND TimeEnt.EntryID NOT IN (SELECT EntryID FROM CTE_Tax_WO_Invs)
AND TimeEnt.EntryID NOT IN (SELECT EntryID FROM CTE_AfterCutoff_WO_Entries)
AND (ISNULL(ARInv.ARInvoiceDate, TimeEnt.TimeEntryInvDate) / 10000) IN (2016, 2017, 2018, 2019, 2020)
  
UNION ALL  
  
SELECT GBAlloc.MatterID AS [Matter-Key]
, LTRIM(RTRIM(MattInf.MatterInfoMatterNum)) AS [Matter File#]  
, ISNULL(ARInv.ARInvoiceDate,GBAlloc.GBankAllocInfInvDate) AS [Invoice Date]  
, LTRIM(RTRIM(GBAlloc.GBankAllocInfInvNumber)) AS [Invoice#]  
, GBAlloc.GBankAllocInfInvID AS [Invoice Identifier]  
, '' AS [Client Name]  
, '' AS [Matter Name]  
, '' AS [Matter Status]  
, '' AS [Time Keeper]  
, (CASE WHEN GBankAllocInfEntryType IN (1400,1600,1650,6500,2000,2001) OR ISNULL(SLI_Invs.InvoiceID,0)>0 THEN 'Expense' --- 2000,2001 are For Transaction Levy Records  
    WHEN GBankAllocInfEntryType=1700 THEN 'Expense GST'   
    WHEN GBankAllocInfEntryType=1701 THEN 'Expense STax'   
    WHEN GBankAllocInfEntryType IN (1898,1899) THEN 'Expense Writeoff'  
    WHEN GBankAllocInfEntryType=1803 THEN 'Expense GST Writeoff'   
    WHEN GBankAllocInfEntryType IN (1801,1802) THEN 'Expense STax Writeoff'   
    WHEN GBankAllocInfEntryType=2002 THEN 'Expense Admin Fee' END  
  ) AS [Entry Type]  
, GBAlloc.GBankAllocInfAllocID AS [Transaction Identifier]  
, '' AS [Rate-Type]  
, TranIDX.TranIndexDate AS [Entry Date]  
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesNickname)), N'') AS [ActivityCode]  
, '' AS [Task Code/Expense Code]  
, '' AS [Task Name/Expense Name]  
, LTRIM(RTRIM(CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(GBAlloc.GBankAllocInfExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),GBAlloc.GBankAllocInfExplanation)) ELSE ISNULL(GBAlloc.GBankAllocInfExplanation, ActCode.ActivityCodesName) END)) AS [Description]  
, '' AS [Notes]  
, CONVERT(DECIMAL(18,2),CASE WHEN (GBAlloc.GBankAllocInfQuantity = 0) THEN 1 ELSE GBAlloc.GBankAllocInfQuantity END) AS [Hours/Quantity]  
, CONVERT(DECIMAL(18,2),CASE WHEN (GBAlloc.GBankAllocInfRate = 0) THEN GBAlloc.GBankAllocInfAmount ELSE GBAlloc.GBankAllocInfRate END) AS [Rate/Price]  
, '' AS [Billing-Type]  
, 0 AS [Fees Owed]
, (CASE WHEN GBankAllocInfEntryType IN (1400,1600,1650,6500,2000,2001,1898,1899) OR ISNULL(SLI_Invs.InvoiceID,0)>0 THEN CONVERT(DECIMAL(18,2),GBAlloc.GBankAllocInfAmount) ELSE 0 END) AS [Cost Owed]
, 0 AS [Finance Charge]
, 0 AS [Fee Tax1]
, (CASE WHEN ISNULL(SLI_Invs.InvoiceID,0)>0 THEN 0 ELSE (CASE WHEN GBankAllocInfEntryType IN (1700,1803)  THEN CONVERT(DECIMAL(18,2),GBAlloc.GBankAllocInfAmount) ELSE 0 END) END) AS [Cost Tax1]
, 0 AS [Fee Tax2]
, (CASE WHEN ISNULL(SLI_Invs.InvoiceID,0)>0 THEN 0 ELSE (CASE WHEN GBankAllocInfEntryType IN (1701,1801,1802) THEN CONVERT(DECIMAL(18,2),GBAlloc.GBankAllocInfAmount) ELSE 0 END) END) AS [Cost Tax2]
, CONVERT(DECIMAL(18,2),GBAlloc.GBankAllocInfAmount) AS [AR Balance]  
, '' AS [Comment for Analyst]  
, CASE WHEN (GBankAllocInfEntryType = 1600) THEN 'Soft' ELSE 'Hard' END AS [Hard/Soft]  
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesName)), N'') AS [ActivityCodesName]  
, '' AS [TaskListName]  
, CONVERT(NVARCHAR(500),ISNULL((CASE WHEN GBankAllocInfEntryType=2000 THEN 'Real Estate' WHEN GBankAllocInfEntryType=2001 THEN 'Civil Litigation' END),'')) AS [Type_Of_TransactionLevy]  
, ARInv.ARInvoiceInvNumber AS [Original Invoice#]
, IBA.Batch_Number  
  
FROM GBAlloc  
INNER JOIN dbo.TranIDX ON dbo.TranIDX.TranIndexSequenceID = dbo.GBAlloc.GBankAllocInfAllocID  
INNER JOIN MattInf ON GBAlloc.MatterID = MattInf.MatterID  
INNER JOIN ARInv ON GBAlloc.GBankAllocInfInvID = ARInv.InvoiceID  
LEFT OUTER JOIN ActCode ON GBAlloc.GBankAllocInfActivityID = ActCode.ActivityCodesID  
INNER JOIN Zzzz_vView_Invoice_Batch_Assigned AS IBA ON IBA.Invoice_ID = ARInv.InvoiceID  
LEFT OUTER JOIN CTE_SingleLine_Item_Invoices AS SLI_Invs ON SLI_Invs.InvoiceID = GBAlloc.GBankAllocInfInvID AND SLI_Invs.EntryType='E'  
  
WHERE 0=0  
AND GBankAllocInfStatus=0  
AND GBankAllocInfInvNumber<>0  
--AND GBankAllocInfEntryType IN (1400,1600,1650,6500,2000,2001,2002,1700,1701,1898,1899,1803,1801,1802)
AND GBankAllocInfEntryType IN (1400,1600,1650,6500,2000,2001,2002,1700,1701)  
AND (ISNULL(ARInv.ARInvoiceDate,GBAlloc.GBankAllocInfInvDate) / 10000) IN (2016, 2017, 2018, 2019, 2020)


GO


IF object_ID(N'[dbo].[24_Transaction_Levy]') IS NOT NULL 
           DROP VIEW [dbo].[24_Transaction_Levy]
GO

CREATE   VIEW [dbo].[24_Transaction_Levy]
AS
SELECT dbo.GBAlloc.GBankAllocInfAllocID AS [Expense Identifier], dbo.MattInf.MatterID AS [Matter Identifier], dbo.ClntInf.ClientInfoClientID, LTRIM(RTRIM(dbo.ClntInf.ClientInfoClientNum)) AS ClientInfoClientNum, LTRIM(RTRIM(dbo.ClntInf.ClientInfoSortName)) AS ClientInfoSortName, 
 dbo.MattInf.MatterID AS [Matter ID]
 ,LTRIM(RTRIM(CASE WHEN (dbo.MATTINF.MatterInfoStatus = 0) THEN dbo.MATTINF.MatterInfoMatterNum ELSE SUBSTRING(dbo.MATTINF.MatterInfoMatterNum, 3, 15) END)) AS [Matter File#]
 , LTRIM(RTRIM(dbo.MattInf.MatterInfoMatterNum)) AS MatterFileNumberOrig
 , ISNULL(LTRIM(RTRIM(dbo.MattInf.MatterInfoFileDesc)), N'') AS MatterName, LTRIM(RTRIM(dbo.LawInf.LawInfLawyerName)) AS LawInfLawyerName, 'Billable' AS Type, 
case when dbo.TranIDX.TranIndexDate<>0 then CONVERT(char(10), CONVERT(datetime, CONVERT(char(8), dbo.TranIDX.TranIndexDate)), 110) else '' end AS Date_Transaction
, CONVERT(DECIMAL(18,2),CASE WHEN (GBankAllocInfQuantity = 0) THEN 1 ELSE GBankAllocInfQuantity END) AS Expense_Quantity, 
 CONVERT(DECIMAL(18,2),CASE WHEN (GBankAllocInfRate = 0) THEN GBankAllocInfAmount ELSE GBankAllocInfRate END) AS Expense_Price, CONVERT(DECIMAL(18,2)
 ,CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 2000) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 2001) OR 
 (dbo.GBAlloc.GBankAllocInfEntryType = 2002) 
 --OR (dbo.GBAlloc.GBankAllocInfEntryType = 2015) 
 THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END) AS Expense_Value, dbo.GBAlloc.GBankAllocInfGSTCat, 0 AS Tax2Rate, 
 ISNULL(dbo.GBComm.GBankCommInfPaidTo, '') AS [Paid To]
,LTRIM(RTRIM(CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(GBAlloc.GBankAllocInfExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),GBAlloc.GBankAllocInfExplanation)) ELSE ISNULL(GBAlloc.GBankAllocInfExplanation, ActCode.ActivityCodesName) END)) AS [Expense Description]
, CASE WHEN (GBankAllocInfEntryType = 1600) 
 THEN 'Soft' ELSE 'Hard' END AS [Hard/Soft],
 CASE WHEN (GBankAllocInfEntryType = 1600) 
 THEN '' ELSE 'Migrated Hard Cost' END AS [Notes],
 dbo.GBAlloc.GBankAllocInfEntryType
 , ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesName)), N'') AS Expense_Code_Name
 , ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesNickname)), N'') AS Expense_Code
 , dbo.GBAlloc.GBankAllocInfInvID, 
 dbo.MattInf.MatterInfoStatus AS Status, dbo.GBAlloc.GBankAllocInfHoldFlag, dbo.MattInf.MatterInfoCreditHold, dbo.MattInf.MatterInfoGSTDisbs, dbo.MattInf.MatterInfoSalesTaxDisbs, 
 dbo.GBAlloc.GBankAllocInfTaxStatus
 , (CASE WHEN dbo.GBAlloc.GBankAllocInfEntryType=2000 THEN 'Real Estate' WHEN dbo.GBAlloc.GBankAllocInfEntryType=2001 THEN 'Civil Litigation' ELSE '' END) AS Levy_Type
FROM dbo.GBComm RIGHT OUTER JOIN
 dbo.TranIDX INNER JOIN
 dbo.GBAlloc ON dbo.TranIDX.TranIndexSequenceID = dbo.GBAlloc.GBankAllocInfAllocID INNER JOIN
 dbo.LawInf INNER JOIN
 dbo.MattInf LEFT OUTER JOIN
 dbo.ClntInf ON dbo.MattInf.ClientInfoClientID = dbo.ClntInf.ClientInfoClientID ON dbo.LawInf.LawyerID = dbo.MattInf.MatterInfoRespLwyr ON dbo.TranIDX.MatterID = dbo.MattInf.MatterID ON 
 dbo.GBComm.GBankCommInfID = dbo.GBAlloc.GBankAllocInfCheckID LEFT OUTER JOIN
 dbo.ActCode ON dbo.GBAlloc.GBankAllocInfActivityID = dbo.ActCode.ActivityCodesID
WHERE (dbo.GBAlloc.GBankAllocInfStatus = 0) 
AND (CASE WHEN (dbo.GBAlloc.GBankAllocInfEntryType = 2000) OR
 (dbo.GBAlloc.GBankAllocInfEntryType = 2001) OR 
 (dbo.GBAlloc.GBankAllocInfEntryType = 2002)
 THEN dbo.GBAlloc.GBankAllocInfAmount ELSE 0 END <> 0) 
AND (dbo.GBAlloc.GBankAllocInfInvID = 0) 
--AND (dbo.MattInf.MatterInfoStatus = 0)
AND (dbo.MattInf.MatterInfoStatus <>2)

GO


IF object_ID(N'[dbo].[0025_tabs_WriteOffArchive]') IS NOT NULL 
           DROP VIEW [dbo].[0025_tabs_WriteOffArchive]
GO

-- ============================================================================
-- 25. dbo.[0025_tabs_WriteOffArchive]
-- ============================================================================
CREATE   VIEW dbo.[0025_tabs_WriteOffArchive] AS
WITH WriteOffArchiveCTE AS (
    SELECT 
        ROW_NUMBER() OVER (ORDER BY p.Entry_Number)                     AS SourceID,
        REPLACE(p.Matter_Number, '-', '.')                              AS CLIENT_ID,
        p.Invoice_Number                                               AS INVOICE,
        CASE 
            WHEN LEN(CAST(p.[Date] AS VARCHAR(20))) = 8 AND ISNUMERIC(CAST(p.[Date] AS VARCHAR(20))) = 1
            THEN STUFF(STUFF(CAST(p.[Date] AS VARCHAR(20)), 5, 0, '-'), 8, 0, '-')
            ELSE ISNULL(CAST(p.[Date] AS VARCHAR(50)), '')
        END                                                             AS [DATE],
        'WO'                                                           AS SOURCE,
        CAST(ISNULL(p.Amount, 0) AS DECIMAL(18,2))                     AS AMOUNT,
        LEFT(ISNULL(p.[Description], 'Write-Off Archive'), 1024)        AS DESCRIPTION
    FROM dbo.[39_All_Invoice_Payment_Allocation] p
    WHERE LOWER(p.[Type]) LIKE '%write%' 
       OR LOWER(p.[Type]) LIKE '%wo%'
       OR LOWER(p.[Description]) LIKE '%write%'
)
SELECT * FROM WriteOffArchiveCTE;

GO


IF object_ID(N'[dbo].[40_FDRC_All_InvoiceBreakdown-2021-2026]') IS NOT NULL 
           DROP VIEW [dbo].[40_FDRC_All_InvoiceBreakdown-2021-2026]
GO
CREATE     VIEW [dbo].[40_FDRC_All_InvoiceBreakdown-2021-2026]
AS  
WITH CTE_SingleLine_Item_Count AS  
    (  
    SELECT 'T' AS EntryType, TimeEnt.TimeEntryInvID AS InvoiceID, COUNT(TimeEnt.EntryID) AS Total_Records, SUM(CASE WHEN TranIDX.TranIndexEntryType IN (301,400,302,401) THEN 1 ELSE 0 END) AS Tax_Records  
    FROM TimeEnt  
    INNER JOIN TranIDX ON dbo.TimeEnt.EntryID = TranIDX.TranIndexSequenceID  
    WHERE 0=0  
    AND dbo.TranIDX.TranIndexStatus = 0  
    AND TimeEnt.TimeEntryInvID<>0  
    AND TranIDX.TranIndexEntryType IN (1,2,3,200,300,301,400,302,401,998,999,801,803)  
    --AND TimeEnt.EntryID NOT IN (SELECT EntryID FROM CTE_Tax_WO_Invs_4SLI)  
    GROUP BY TimeEnt.TimeEntryInvID  
  
    UNION ALL  
  
    SELECT 'E' AS EntryType, GBAlloc.GBankAllocInfInvID AS InvoiceID, COUNT(GBAlloc.GBankAllocInfAllocID) AS Total_Records, SUM(CASE WHEN GBankAllocInfEntryType IN (1700,1701,1803,1801,1802) THEN 1 ELSE 0 END) AS Tax_Records  
    FROM GBAlloc  
    WHERE 0=0  
    AND GBankAllocInfStatus=0  
    AND GBankAllocInfInvNumber<>0  
    AND GBankAllocInfEntryType IN (1400,1600,1650,6500,2000,2001,2002,1700,1701,1898,1899,1803,1801,1802)  
    GROUP BY GBAlloc.GBankAllocInfInvID  
    )  
, CTE_SingleLine_Item_Invoices AS  
    (  
        SELECT *   
        FROM CTE_SingleLine_Item_Count  
        WHERE Total_Records=Tax_Records  
    )  
, CTE_AfterCutoff_WO_Entries AS
    (
        SELECT DISTINCT TimeEnt.EntryID --, 'T' AS EntryType
        FROM TimeEnt  
        INNER JOIN TranIDX ON dbo.TimeEnt.EntryID = TranIDX.TranIndexSequenceID  
        INNER JOIN MattInf ON TimeEnt.MatterID = MattInf.MatterID  
        INNER JOIN ARInv ON TimeEnt.TimeEntryInvID = ARInv.InvoiceID  
  
        WHERE 0=0  
        AND dbo.TranIDX.TranIndexStatus = 0  
        AND TimeEnt.TimeEntryInvID<>0 
        AND TranIDX.TranIndexEntryType IN (801,803,998,999)
        AND TimeEnt.TimeEntryDate>CONCAT(YEAR(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1)), RIGHT(CONCAT('00',MONTH(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1))),2), RIGHT(CONCAT('00',DAY(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1))),2))
    )
  
SELECT TimeEnt.MatterID AS [Matter-Key]
, LTRIM(RTRIM(MattInf.MatterInfoMatterNum)) AS [Matter File#]  
, ISNULL(ARInv.ARInvoiceDate,TimeEnt.TimeEntryInvDate) AS [Invoice Date]  
, LTRIM(RTRIM(TimeEnt.TimeEntryInvNumber)) AS [Invoice#]  
, TimeEnt.TimeEntryInvID AS [Invoice Identifier]  
, '' AS [Client Name]  
, '' AS [Matter Name]  
, '' AS [Matter Status]  
, LTRIM(RTRIM(LawInf.LawInfLawyerName)) AS [Time Keeper]  
, (CASE WHEN TranIDX.TranIndexEntryType IN (1,2,3,200,300) OR ISNULL(SLI_Invs.InvoiceID,0)>0 THEN 'Time'   
    WHEN TranIDX.TranIndexEntryType IN (301,400) THEN 'Time GST'  
    WHEN TranIDX.TranIndexEntryType IN (302,401) THEN 'Time STax'  
    WHEN TranIDX.TranIndexEntryType IN (998,999) THEN 'Time Writeoff'  
    WHEN TranIDX.TranIndexEntryType=803 THEN 'Time GST Writeoff'  
    WHEN TranIDX.TranIndexEntryType=801 THEN 'Time STax Writeoff'  
END) AS [Entry Type]  
, TimeEnt.EntryID AS [Transaction Identifier]  
, '' AS [Rate-Type]  
, TimeEnt.TimeEntryDate AS [Entry Date]  
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesNickname)), N'') AS [ActivityCode]  
, ISNULL(LTRIM(RTRIM(dbo.TaskList.TaskListNickName)), N'') AS [Task Code/Expense Code]  
, '' AS [Task Name/Expense Name]  
, LTRIM(RTRIM(CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(TimeEnt.TimeEntryExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),TimeEnt.TimeEntryExplanation)) ELSE ISNULL(TimeEnt.TimeEntryExplanation, ActCode.ActivityCodesName) END)) AS [Description]  
, '' AS [Notes]  
, CONVERT(DECIMAL(18, 2),CASE WHEN --(TaskList.TaskListCategory = 1) AND --commented to get the Hours/Quantity values
            (LEN(TimeEnt.TimeEntryActualHours) <> 10) THEN CAST(TimeEnt.TimeEntryActualHours / 3600.0 AS decimal(18, 6)) ELSE 0 END) AS [Hours/Quantity]  
, CONVERT(DECIMAL(18, 2),TimeEnt.TimeEntryActualRate) AS [Rate/Price]  
, '' AS [Billing-Type]  
, (CASE WHEN TranIDX.TranIndexEntryType IN (1,2,3,200,300,998,999) OR ISNULL(SLI_Invs.InvoiceID,0)>0 THEN CONVERT(DECIMAL(18,2),TimeEnt.TimeEntryAmount) ELSE 0 END) AS [Fees Owed]
, 0 AS [Cost Owed]
, 0 AS [Finance Charge]
, (CASE WHEN TranIDX.TranIndexEntryType IN (301,400,803) THEN CONVERT(DECIMAL(18,2),TimeEnt.TimeEntryAmount) ELSE 0 END) AS [Fee Tax1]
, 0 AS [Cost Tax1]
, (CASE WHEN TranIDX.TranIndexEntryType IN (302,401,801) THEN CONVERT(DECIMAL(18,2),TimeEnt.TimeEntryAmount) ELSE 0 END) AS [Fee Tax2]
, 0 AS [Cost Tax2]
, CONVERT(DECIMAL(18,2),TimeEnt.TimeEntryAmount) AS [AR Balance]  
, '' AS [Comment for Analyst]  
, '' AS [Hard/Soft]  
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesName)), N'') AS [ActivityCodesName]  
, ISNULL(LTRIM(RTRIM(dbo.TaskList.TaskListName)), N'') AS [TaskListName]  
, CONVERT(NVARCHAR(500),'') AS [Type_Of_TransactionLevy]  
, ARInv.ARInvoiceInvNumber AS [Original Invoice#]
, IBA.Batch_Number  
  
FROM TimeEnt  
INNER JOIN TranIDX ON dbo.TimeEnt.EntryID = TranIDX.TranIndexSequenceID  
INNER JOIN MattInf ON TimeEnt.MatterID = MattInf.MatterID  
INNER JOIN ARInv ON TimeEnt.TimeEntryInvID = ARInv.InvoiceID  
LEFT OUTER JOIN LawInf ON LawInf.LawyerID = TimeEnt.LawyerID  
LEFT OUTER JOIN ActCode ON TimeEnt.TimeEntryActivity = ActCode.ActivityCodesID  
LEFT OUTER JOIN TaskList ON TimeEnt.AreaOfLawID = TaskList.TaskListID AND TaskList.TaskListCategory=1 AND TaskListNickName<>'BW'
INNER JOIN Zzzz_vView_Invoice_Batch_Assigned AS IBA ON IBA.Invoice_ID = ARInv.InvoiceID  
LEFT OUTER JOIN CTE_SingleLine_Item_Invoices AS SLI_Invs ON SLI_Invs.InvoiceID = TimeEnt.TimeEntryInvID AND SLI_Invs.EntryType='T'  
  
WHERE 0=0  
AND dbo.TranIDX.TranIndexStatus = 0  
AND TimeEnt.TimeEntryInvID<>0  
AND TranIDX.TranIndexEntryType IN (1,2,3,200,300,301,400,302,401,998,999,801,803)  
--AND TimeEnt.EntryID NOT IN (SELECT EntryID FROM CTE_Tax_WO_Invs)
AND TimeEnt.EntryID NOT IN (SELECT EntryID FROM CTE_AfterCutoff_WO_Entries)
AND (ISNULL(ARInv.ARInvoiceDate, TimeEnt.TimeEntryInvDate) / 10000) IN (2021, 2022, 2023, 2024, 2025, 2026)
  
UNION ALL  
  
SELECT GBAlloc.MatterID AS [Matter-Key]
, LTRIM(RTRIM(MattInf.MatterInfoMatterNum)) AS [Matter File#]  
, ISNULL(ARInv.ARInvoiceDate,GBAlloc.GBankAllocInfInvDate) AS [Invoice Date]  
, LTRIM(RTRIM(GBAlloc.GBankAllocInfInvNumber)) AS [Invoice#]  
, GBAlloc.GBankAllocInfInvID AS [Invoice Identifier]  
, '' AS [Client Name]  
, '' AS [Matter Name]  
, '' AS [Matter Status]  
, '' AS [Time Keeper]  
, (CASE WHEN GBankAllocInfEntryType IN (1400,1600,1650,6500,2000,2001) OR ISNULL(SLI_Invs.InvoiceID,0)>0 THEN 'Expense' --- 2000,2001 are For Transaction Levy Records  
    WHEN GBankAllocInfEntryType=1700 THEN 'Expense GST'   
    WHEN GBankAllocInfEntryType=1701 THEN 'Expense STax'   
    WHEN GBankAllocInfEntryType IN (1898,1899) THEN 'Expense Writeoff'  
    WHEN GBankAllocInfEntryType=1803 THEN 'Expense GST Writeoff'   
    WHEN GBankAllocInfEntryType IN (1801,1802) THEN 'Expense STax Writeoff'   
    WHEN GBankAllocInfEntryType=2002 THEN 'Expense Admin Fee' END  
  ) AS [Entry Type]  
, GBAlloc.GBankAllocInfAllocID AS [Transaction Identifier]  
, '' AS [Rate-Type]  
, TranIDX.TranIndexDate AS [Entry Date]  
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesNickname)), N'') AS [ActivityCode]  
, '' AS [Task Code/Expense Code]  
, '' AS [Task Name/Expense Name]  
, LTRIM(RTRIM(CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(GBAlloc.GBankAllocInfExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),GBAlloc.GBankAllocInfExplanation)) ELSE ISNULL(GBAlloc.GBankAllocInfExplanation, ActCode.ActivityCodesName) END)) AS [Description]  
, '' AS [Notes]  
, CONVERT(DECIMAL(18,2),CASE WHEN (GBAlloc.GBankAllocInfQuantity = 0) THEN 1 ELSE GBAlloc.GBankAllocInfQuantity END) AS [Hours/Quantity]  
, CONVERT(DECIMAL(18,2),CASE WHEN (GBAlloc.GBankAllocInfRate = 0) THEN GBAlloc.GBankAllocInfAmount ELSE GBAlloc.GBankAllocInfRate END) AS [Rate/Price]  
, '' AS [Billing-Type]  
, 0 AS [Fees Owed]
, (CASE WHEN GBankAllocInfEntryType IN (1400,1600,1650,6500,2000,2001,1898,1899) OR ISNULL(SLI_Invs.InvoiceID,0)>0 THEN CONVERT(DECIMAL(18,2),GBAlloc.GBankAllocInfAmount) ELSE 0 END) AS [Cost Owed]
, 0 AS [Finance Charge]
, 0 AS [Fee Tax1]
, (CASE WHEN ISNULL(SLI_Invs.InvoiceID,0)>0 THEN 0 ELSE (CASE WHEN GBankAllocInfEntryType IN (1700,1803)  THEN CONVERT(DECIMAL(18,2),GBAlloc.GBankAllocInfAmount) ELSE 0 END) END) AS [Cost Tax1]
, 0 AS [Fee Tax2]
, (CASE WHEN ISNULL(SLI_Invs.InvoiceID,0)>0 THEN 0 ELSE (CASE WHEN GBankAllocInfEntryType IN (1701,1801,1802) THEN CONVERT(DECIMAL(18,2),GBAlloc.GBankAllocInfAmount) ELSE 0 END) END) AS [Cost Tax2]
, CONVERT(DECIMAL(18,2),GBAlloc.GBankAllocInfAmount) AS [AR Balance]  
, '' AS [Comment for Analyst]  
, CASE WHEN (GBankAllocInfEntryType = 1600) THEN 'Soft' ELSE 'Hard' END AS [Hard/Soft]  
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesName)), N'') AS [ActivityCodesName]  
, '' AS [TaskListName]  
, CONVERT(NVARCHAR(500),ISNULL((CASE WHEN GBankAllocInfEntryType=2000 THEN 'Real Estate' WHEN GBankAllocInfEntryType=2001 THEN 'Civil Litigation' END),'')) AS [Type_Of_TransactionLevy]  
, ARInv.ARInvoiceInvNumber AS [Original Invoice#]
, IBA.Batch_Number  
  
FROM GBAlloc  
INNER JOIN dbo.TranIDX ON dbo.TranIDX.TranIndexSequenceID = dbo.GBAlloc.GBankAllocInfAllocID  
INNER JOIN MattInf ON GBAlloc.MatterID = MattInf.MatterID  
INNER JOIN ARInv ON GBAlloc.GBankAllocInfInvID = ARInv.InvoiceID  
LEFT OUTER JOIN ActCode ON GBAlloc.GBankAllocInfActivityID = ActCode.ActivityCodesID  
INNER JOIN Zzzz_vView_Invoice_Batch_Assigned AS IBA ON IBA.Invoice_ID = ARInv.InvoiceID  
LEFT OUTER JOIN CTE_SingleLine_Item_Invoices AS SLI_Invs ON SLI_Invs.InvoiceID = GBAlloc.GBankAllocInfInvID AND SLI_Invs.EntryType='E'  
  
WHERE 0=0  
AND GBankAllocInfStatus=0  
AND GBankAllocInfInvNumber<>0  
--AND GBankAllocInfEntryType IN (1400,1600,1650,6500,2000,2001,2002,1700,1701,1898,1899,1803,1801,1802)
AND GBankAllocInfEntryType IN (1400,1600,1650,6500,2000,2001,2002,1700,1701)  
AND (ISNULL(ARInv.ARInvoiceDate,GBAlloc.GBankAllocInfInvDate) / 10000) IN (2021, 2022, 2023, 2024, 2025, 2026)


GO


IF object_ID(N'[dbo].[25_All_Trust_Admin_Fee_And_Trans_Levy]') IS NOT NULL 
           DROP VIEW [dbo].[25_All_Trust_Admin_Fee_And_Trans_Levy]
GO

CREATE   VIEW [dbo].[25_All_Trust_Admin_Fee_And_Trans_Levy]
AS
SELECT TranIDX.TranIndexSequenceID AS [MatterLevy-Key]
, LTRIM(RTRIM(CASE WHEN CHARINDEX('  ', MattInf.MatterInfoMatterNum) - 1>0 THEN LTRIM(RTRIM(LEFT(MattInf.MatterInfoMatterNum,CHARINDEX('  ', MattInf.MatterInfoMatterNum) - 1))) ELSE LTRIM(RTRIM(MattInf.MatterInfoMatterNum)) END)) AS [Matter File#]
, '' AS [Client Name]
, '' AS [Matter Name]
, (CASE WHEN (len(TranIDX.TranIndexDate) = 8) THEN CONVERT(DATETIME, CONVERT(CHAR(8), TranIDX.TranIndexDate)) ELSE TranIDX.TranIndexDate END) AS [Entry Date]
, '' AS [Payable Mode]
, GBAlloc.GBankAllocInfAmount AS [Amount]
, '' AS [Billing]
, LTRIM(RTRIM(LawInf.LawInfNickName)) AS [Timekeeper]
, '' AS [Taxable]
, (CASE WHEN TranIDX.TranIndexEntryType=2000 THEN 'Real Estate' WHEN TranIDX.TranIndexEntryType=2001 THEN 'Civil Litigation' WHEN TranIDX.TranIndexEntryType=2002 THEN 'TAF' END) AS [Levy Type]
, '' AS [Document Registered]
, MattInf.MatterID AS Matter_Key
, LTRIM(RTRIM(LawInf.LawInfLawyerName)) AS LawInfLawyerName

FROM TranIDX 
INNER JOIN GBAlloc ON TranIDX.TranIndexSequenceID = GBAlloc.GBankAllocInfAllocID
LEFT OUTER JOIN MattInf ON MattInf.MatterID = TranIDX.MatterID
LEFT OUTER JOIN AreaLaw ON AreaLaw.AreaOfLawID = MattInf.MatterInfoTypeofLaw
LEFT OUTER JOIN LawInf ON LawInf.LawyerID = MattInf.MatterInfoRespLwyr

WHERE 0=0
AND TranIDX.TranIndexEntryType IN (2000,2001,2002)
AND TranIDX.TranIndexStatus<>2


GO


IF object_ID(N'[dbo].[0026_tabs_WriteOffLedgerAlloc]') IS NOT NULL 
           DROP VIEW [dbo].[0026_tabs_WriteOffLedgerAlloc]
GO

-- ============================================================================
-- 26. dbo.[0026_tabs_WriteOffLedgerAlloc]
-- ============================================================================
CREATE   VIEW dbo.[0026_tabs_WriteOffLedgerAlloc] AS
WITH WriteOffLedgerCTE AS (
    SELECT 
        ROW_NUMBER() OVER (ORDER BY p.Entry_Number)                     AS SourceID,
        REPLACE(p.Matter_Number, '-', '.')                              AS CLIENT_ID,
        p.Invoice_Number                                               AS INVOICE,
        CAST(p.Entry_Number AS VARCHAR(50))                            AS ALLOC_REF,
        CASE 
            WHEN LEN(CAST(p.[Date] AS VARCHAR(20))) = 8 AND ISNUMERIC(CAST(p.[Date] AS VARCHAR(20))) = 1
            THEN STUFF(STUFF(CAST(p.[Date] AS VARCHAR(20)), 5, 0, '-'), 8, 0, '-')
            ELSE ISNULL(CAST(p.[Date] AS VARCHAR(50)), '')
        END                                                             AS [DATE],
        'W'                                                            AS ALLOC_TYPE,
        CAST(ISNULL(p.Amount, 0) AS DECIMAL(18,2))                     AS ALLOC_AMOUNT
    FROM dbo.[39_All_Invoice_Payment_Allocation] p
    WHERE LOWER(p.[Type]) LIKE '%write%' 
       OR LOWER(p.[Type]) LIKE '%wo%'
       OR LOWER(p.[Description]) LIKE '%write%'
)
SELECT * FROM WriteOffLedgerCTE;

GO


IF object_ID(N'[dbo].[26_Trust_Transactions]') IS NOT NULL 
           DROP VIEW [dbo].[26_Trust_Transactions]
GO

CREATE   VIEW [dbo].[26_Trust_Transactions]
AS
WITH CTE_TrustBankDetail
AS
(
SELECT
 dbo.TBRecInf.TBankRecInfoStatus,
 dbo.TBAcctI.TBankAcctInfBankAccountID,
 dbo.TBAcctI.TBankAcctInfNickName,
 dbo.TBAcctI.TBankAcctInfBank,
  dbo.GLAcct.GLAccountNickName,
 dbo.GLAcct.GLAccountAcctName,
 (CASE WHEN MAX(dbo.TBRecInf.TBankRecInfoEndDate) <> 0 THEN CONVERT(DATE, CONVERT(CHAR(8), MAX(dbo.TBRecInf.TBankRecInfoEndDate))) ELSE '' END) AS TBankRecoDate
 ,max(isnull(dbo.TBRecInf.TBankRecInfoRecID,0)) as TBankRecInfoRecID
FROM dbo.TBAcctI
LEFT OUTER JOIN dbo.TBRecInf ON dbo.TBRecInf.TBankRecInfoAcctID = dbo.TBAcctI.TBankAcctInfBankAccountID
LEFT OUTER JOIN dbo.GLAcct ON dbo.TBAcctI.TBankAcctInfGLAccountID = dbo.GLAcct.GLAcctID
GROUP BY dbo.TBRecInf.TBankRecInfoStatus,
 dbo.TBAcctI.TBankAcctInfBankAccountID,
 dbo.TBAcctI.TBankAcctInfNickName,
 dbo.TBAcctI.TBankAcctInfBank,
  dbo.GLAcct.GLAccountNickName,
 dbo.GLAcct.GLAccountAcctName
HAVING (ISNULL(dbo.TBRecInf.TBankRecInfoStatus,0) = 0)
)

SELECT 
LTRIM(RTRIM(CASE WHEN (dbo.MATTINF.MatterInfoStatus = 0) THEN dbo.MATTINF.MatterInfoMatterNum ELSE SUBSTRING(dbo.MATTINF.MatterInfoMatterNum, 3, 15) END)) AS [Matter File#]
,CASE WHEN TranIndexDate <> 0 THEN CONVERT(char(10), CONVERT(date, CONVERT(char(8), TranIndexDate)), 110) ELSE '' END AS [Transaction Date]
,LTRIM(RTRIM(dbo.ClntInf.ClientInfoSortName)) as [Client Name]
,ISNULL(RTRIM(LTRIM(dbo.MattInf.MatterInfoFileDesc)), '') AS [Matter Name]
, '' as [Transaction Type]
,LTRIM(RTRIM(dbo.TBComm.TBankCommInfCheck)) AS [Reference #]
,LTRIM(RTRIM(dbo.TBComm.TBankCommInfPaidTo)) AS [Payee]
,ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesName)), N'') + ISNULL(LTRIM(RTRIM(dbo.TBAlloc.TBankAllocInfExplanation)), N'') AS Memo
, '' AS Memo2
, CONVERT(DECIMAL(18,2),CASE WHEN (TranIndexEntryType = 2049) OR (TranIndexEntryType = 2053) OR (TranIndexEntryType = 2052) THEN Tbankallocinfoamount * -1 ELSE Tbankallocinfoamount END) AS [Amount]
, '' as [ChartOfAccount]
,LTRIM(RTRIM(CTE_TrustBankDetail.TBankAcctInfNickName))+' - '+LTRIM(RTRIM(CTE_TrustBankDetail.TBankAcctInfBank)) AS [Bank Name]
,LTRIM(RTRIM(CTE_TrustBankDetail.GLAccountNickName)) AS [Account#]
,LTRIM(RTRIM(CTE_TrustBankDetail.GLAccountAcctName)) AS [AccountName]
, (CASE DBO.TBComm.TBankCommInfCashCheck 
  WHEN 0 THEN 'None' WHEN 1 THEN 'Cheque' WHEN 17 THEN 'Cheque' 
  WHEN 2 THEN 'Cash' WHEN 18 THEN 'Cash' 
  WHEN 3 THEN 'Credit Card' WHEN 19 THEN 'Credit Card' 
  WHEN 4 THEN 'Other' WHEN 20 THEN 'Other' 
  WHEN 5 THEN 'Bank Cheque' WHEN 21 THEN 'Bank Cheque' 
  WHEN 6 THEN 'Direct Deposit' WHEN 22 THEN 'Direct Deposit' 
  WHEN 7 THEN 'Money Order' WHEN 23 THEN 'Money Order' 
  WHEN 8 THEN 'Wire' WHEN 24 THEN 'Wire' 
  WHEN 9 THEN 'Certified Cheque' WHEN 25 THEN 'Certified Cheque' 
  WHEN 11 THEN 'e-Transfer' WHEN 27 THEN 'e-Transfer' 
  WHEN 28 THEN 'Debit' WHEN 81 THEN 'Void'
 END) as [Transaction Method]
,dbo.TBAlloc.TBankAllocInfAllocID as [ImportIdentifier]
,'' as [Cleared Date]
, LTRIM(RTRIM(MattInf.MatterInfoMatterNum)) as MatterNumberOrig
 ,dbo.MattInf.MatterID as Matter_Key, 
 dbo.ClntInf.ClientInfoClientID as Client_Key,
 LTRIM(RTRIM(dbo.ClntInf.ClientInfoClientNum)) as Client_Number, 
 CONVERT(DECIMAL(18,2),dbo.TBAlloc.TBankAllocInfoAmount) AS TBankAllocInfoAmount,
 LTRIM(RTRIM(CTE_TrustBankDetail.TBankAcctInfBankAccountID)) AS TBankAcctInfBankAccountID,
 --dbo.TranIDX.TranIndexBillOrderID as [Entry#],
 dbo.TBAlloc.TBankAllocInfoCheckID as [Entry#],
 dbo.TranIDX.TranIndexEntryType,
 dbo.TranIDX.TranIndexStatus,
 dbo.TBAlloc.TBankAllocInfAllocID,
 dbo.TBAlloc.TBankAllocInfInvDate,
 dbo.TBAlloc.TBankAllocInfInvNumber,
 dbo.TBAlloc.TBankAllocInfoEntryType,
 LTRIM(RTRIM(dbo.ActCode.ActivityCodesNickname)) as ActivityCodesNickname,
 LTRIM(RTRIM(dbo.ActCode.ActivityCodesName)) as ActivityCodesName,
 LTRIM(RTRIM(dbo.TBAlloc.TBankAllocInfExplanation)) as TBankAllocInfExplanation,
 dbo.TBComm.TBankCommInfDate,
 dbo.TranIDX.TranIndexDate,
 dbo.TBComm.TBankCommInfEntryType,
 CONVERT(DECIMAL(18,2),dbo.TBComm.TBankCommInfAmount) AS TBankCommInfAmount,
 CONVERT(DECIMAL(18,2),dbo.TBComm.TBankCommInfGSTAmount) AS TBankCommInfGSTAmount,
 CONVERT(DECIMAL(18,2),dbo.TBComm.TBankCommInfExtraAmount) AS TBankCommInfExtraAmount,
 dbo.TBComm.TBankCommInfInvoice,
 dbo.TBComm.TBankCommInfClientCheck,
 (CASE WHEN (TBComm.TBankCommInfBankRecID=-1 or TBComm.TBankCommInfBankRecID > CTE_TrustBankDetaiL.TBankRecInfoRecID OR CONVERT(date,(CASE WHEN TranIndexDate <> 0 THEN CONVERT(char(10), CONVERT(date, CONVERT(char(8), TranIndexDate)), 110) ELSE '' END))>CTE_TrustBankDetail.TBankRecoDate) THEN 'Uncleared' ELSE 'Cleared' END) AS ClearedOrNot

FROM dbo.TranIDX 
INNER JOIN dbo.TBAlloc ON dbo.TranIDX.TranIndexSequenceID = dbo.TBAlloc.TBankAllocInfAllocID
INNER JOIN dbo.TBComm ON dbo.TBAlloc.TBankAllocInfoCheckID = dbo.TBComm.TBankCommInfSequenceID
LEFT OUTER JOIN CTE_TrustBankDetail ON CTE_TrustBankDetail.TBankAcctInfBankAccountID = dbo.TBComm.TBankCommInfAccountID
LEFT OUTER JOIN dbo.ActCode ON dbo.TBAlloc.TBankAllocInfActivityID = dbo.ActCode.ActivityCodesID
LEFT OUTER JOIN dbo.MattInf ON dbo.MattInf.MatterID = dbo.TranIDX.MatterID
LEFT OUTER JOIN dbo.ClntInf ON dbo.MattInf.ClientInfoClientID = dbo.ClntInf.ClientInfoClientID

WHERE (dbo.TranIDX.TranIndexStatus = 0)

GO


IF object_ID(N'[dbo].[0027_tabs_WriteOffStatementDetailAlloc]') IS NOT NULL 
           DROP VIEW [dbo].[0027_tabs_WriteOffStatementDetailAlloc]
GO

-- ============================================================================
-- 27. dbo.[0027_tabs_WriteOffStatementDetailAlloc]
-- ============================================================================
CREATE   VIEW dbo.[0027_tabs_WriteOffStatementDetailAlloc] AS
WITH WriteOffDetailCTE AS (
    SELECT 
        ROW_NUMBER() OVER (ORDER BY p.Entry_Number)                     AS SourceID,
        p.Invoice_Number                                               AS INVOICE,
        REPLACE(p.Matter_Number, '-', '.')                              AS CLIENT_ID,
        CASE 
            WHEN LEN(CAST(p.[Date] AS VARCHAR(20))) = 8 AND ISNUMERIC(CAST(p.[Date] AS VARCHAR(20))) = 1
            THEN STUFF(STUFF(CAST(p.[Date] AS VARCHAR(20)), 5, 0, '-'), 8, 0, '-')
            ELSE ISNULL(CAST(p.[Date] AS VARCHAR(50)), '')
        END                                                             AS [DATE],
        'W'                                                            AS ALLOC_TYPE,
        CAST(ISNULL(p.Amount, 0) AS DECIMAL(18,2))                     AS ALLOC_AMOUNT
    FROM dbo.[39_All_Invoice_Payment_Allocation] p
    WHERE LOWER(p.[Type]) LIKE '%write%' 
       OR LOWER(p.[Type]) LIKE '%wo%'
       OR LOWER(p.[Description]) LIKE '%write%'
)
SELECT * FROM WriteOffDetailCTE;

GO


IF object_ID(N'[dbo].[27_TrustBank_Reco_Date]') IS NOT NULL 
           DROP VIEW [dbo].[27_TrustBank_Reco_Date]
GO

CREATE   VIEW [dbo].[27_TrustBank_Reco_Date]
AS
WITH CTE_TrustBankDetail
AS
(
SELECT
 dbo.TBRecInf.TBankRecInfoStatus,
 dbo.TBAcctI.TBankAcctInfBankAccountID,
 LTRIM(RTRIM(dbo.TBAcctI.TBankAcctInfNickName)) AS [Bank Acct#],
 LTRIM(RTRIM(dbo.TBAcctI.TBankAcctInfBank)) as TBankAcctInfBank,
 LTRIM(RTRIM(dbo.TBAcctI.TBankAcctInfNickName)) + ' - ' + LTRIM(RTRIM(dbo.TBAcctI.TBankAcctInfBank)) AS [BankName], 
 LTRIM(RTRIM(dbo.GLAcct.GLAccountNickName)) as GLAccountNickName,
 (CASE WHEN MAX(dbo.TBRecInf.TBankRecInfoEndDate) <> 0 THEN CONVERT(DATE, CONVERT(CHAR(8), MAX(dbo.TBRecInf.TBankRecInfoEndDate))) ELSE '' END) AS TBankRecoDate,
 dbo.TBAcctI.TBankAcctInfBalance

FROM dbo.TBAcctI
LEFT OUTER JOIN dbo.TBRecInf ON dbo.TBRecInf.TBankRecInfoAcctID = dbo.TBAcctI.TBankAcctInfBankAccountID
LEFT OUTER JOIN dbo.GLAcct ON dbo.TBAcctI.TBankAcctInfGLAccountID = dbo.GLAcct.GLAcctID

GROUP BY dbo.TBRecInf.TBankRecInfoStatus,
 dbo.TBAcctI.TBankAcctInfBankAccountID,
 dbo.TBAcctI.TBankAcctInfNickName,
 dbo.TBAcctI.TBankAcctInfBank,
 dbo.GLAcct.GLAccountNickName,
 dbo.TBAcctI.TBankAcctInfBalance
HAVING (ISNULL(dbo.TBRecInf.TBankRecInfoStatus,0) = 0)
)

SELECT * FROM CTE_TrustBankDetail

GO


IF object_ID(N'[dbo].[0028_tabs_APsBanks]') IS NOT NULL 
           DROP VIEW [dbo].[0028_tabs_APsBanks]
GO

-- ============================================================================
-- 28. dbo.[0028_tabs_APsBanks]
-- ============================================================================
CREATE   VIEW dbo.[0028_tabs_APsBanks] AS
WITH APBanksCTE AS (
    SELECT 
        1 AS SourceID,
        '001' AS BANK_ID,
        'Operating Bank Account' AS BANK_NAME,
        'OPERATING' AS ACCOUNT_NUM,
        'O' AS BANK_TYPE
)
SELECT * FROM APBanksCTE;

GO


IF object_ID(N'[dbo].[28_Operating_Bank_All_Transactions]') IS NOT NULL 
           DROP VIEW [dbo].[28_Operating_Bank_All_Transactions]
GO
CREATE   VIEW [dbo].[28_Operating_Bank_All_Transactions]
AS
WITH CTE_GBankDetail
AS
(
SELECT
 dbo.GBRecInf.GBankRecInfoStatus,
 dbo.GBAcctI.GBankAcctInfBankAccountID,
 dbo.GBAcctI.GBankAcctInfNickName,
 dbo.GBAcctI.GBankAcctInfBank,
  dbo.GLAcct.GLAccountNickName,
 dbo.GLAcct.GLAccountAcctName,
 (CASE WHEN MAX(dbo.GBRecInf.GBankRecInfoEndDate) <> 0 THEN CONVERT(DATE, CONVERT(CHAR(8), MAX(dbo.GBRecInf.GBankRecInfoEndDate))) ELSE '' END) AS GBankRecoDate
 ,max(isnull(dbo.GBRecInf.GBankRecInfoRecID,0)) as GBankRecInfoRecID
FROM dbo.GBAcctI
LEFT OUTER JOIN dbo.GBRecInf ON dbo.GBRecInf.GBankRecInfoAcctID = dbo.GBAcctI.GBankAcctInfBankAccountID
LEFT OUTER JOIN dbo.GLAcct ON dbo.GBAcctI.GBankAcctInfGLAccountID = dbo.GLAcct.GLAcctID
GROUP BY dbo.GBRecInf.GBankRecInfoStatus,
 dbo.GBAcctI.GBankAcctInfBankAccountID,
 dbo.GBAcctI.GBankAcctInfNickName,
 dbo.GBAcctI.GBankAcctInfBank,
  dbo.GLAcct.GLAccountNickName,
 dbo.GLAcct.GLAccountAcctName
HAVING (ISNULL(dbo.GBRecInf.GBankRecInfoStatus,0) = 0)
)
SELECT --DISTINCT --roopam change to match report with view
 
 CONVERT(datetime, CONVERT(char(8), dbo.GBComm.GBankCommInfDate)) AS Date,
 dbo.GLAcct.GLAccountNickName as [CosmoLex COA #],
 LTRIM(RTRIM(dbo.GLAcct.GLAccountAcctName)) AS [COA Description],
 '' AS [Transaction Type],
 (CASE DBO.GBComm.GBankCommInfCashOrCheck WHEN 0 THEN 'None' 
  WHEN 1 THEN 'Cheque' WHEN 2 THEN 'Cash' WHEN 3 THEN 'Credit Card'
  WHEN 4 THEN 'Other' WHEN 5 THEN 'Bank Cheque' WHEN 6 THEN 'Direct Deposit'
  WHEN 7 THEN 'Money Order' WHEN 8 THEN 'Wire' WHEN 9 THEN 'Certified Cheque'
  WHEN 11 THEN 'e-Transfer' WHEN 12 THEN 'Debit'
 WHEN 13 THEN 'ACH/eCheque' WHEN 14 THEN 'PayPal'
 END) as [Transaction Method],
 LTRIM(RTRIM(dbo.GBComm.GBankCommInfCheck)) as [Reference #],
 ISNULL(LTRIM(RTRIM(dbo.GBComm.GBankCommInfPaidTo)), '') AS Payee,
 --ISNULL(dbo.[Zzzz_vGBALLOC].GBankAllocInfExplanation, N'') AS Description,
 --LTRIM(RTRIM(CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(dbo.[Zzzz_vGBALLOC].GBankAllocInfExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),dbo.[Zzzz_vGBALLOC].GBankAllocInfExplanation)) ELSE ISNULL(dbo.[Zzzz_vGBALLOC].GBankAllocInfExplanation, ActCode.ActivityCodesName) END)) AS [Memo],
 ISNULL(LTRIM(RTRIM(
    CASE WHEN LEFT(LTRIM(RTRIM(dbo.[Zzzz_vGBALLOC].GBankAllocInfExplanation)),1) = '-'
        THEN CONCAT(CONVERT(NVARCHAR(MAX), ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX), dbo.[Zzzz_vGBALLOC].GBankAllocInfExplanation))
        ELSE 
            COALESCE(NULLIF(LTRIM(RTRIM(dbo.[Zzzz_vGBALLOC].GBankAllocInfExplanation)), ''),ActCode.ActivityCodesName)
    END
)),'') AS [Memo],
 '' as [Memo2],
 CONVERT(DECIMAL(18,2),dbo.[Zzzz_vGBALLOC].Receipt) +
 (CASE WHEN [Zzzz_vGBALLOC].GBankAllocInfEntryType=1400 THEN -CONVERT(DECIMAL(18,2),dbo.[Zzzz_vGBALLOC].[Check]) ELSE CONVERT(DECIMAL(18,2),dbo.[Zzzz_vGBALLOC].[Check]) END) +
 (CASE WHEN [Zzzz_vGBALLOC].GBankAllocInfEntryType=1400 THEN -CONVERT(DECIMAL(18,2),dbo.[Zzzz_vGBALLOC].GST) ELSE CONVERT(DECIMAL(18,2),dbo.[Zzzz_vGBALLOC].GST) END) AS Amount,
 '' as Balance,
 LTRIM(RTRIM(CTE_GBankDetail.GBankAcctInfNickName))+' - '+LTRIM(RTRIM(CTE_GBankDetail.GBankAcctInfBank)) AS [Bank Name],
 dbo.[Zzzz_vGBALLOC].GBankAllocInfCheckID as [Entry #]
  ,LTRIM(RTRIM(CTE_GBankDetail.GLAccountNickName)) AS [Account#]
,LTRIM(RTRIM(CTE_GBankDetail.GLAccountAcctName)) AS [AccountName],
  CONVERT(DECIMAL(18,2),dbo.[Zzzz_vGBALLOC].openingBalance) AS openingBalance,
 CONVERT(DECIMAL(18,2),dbo.[Zzzz_vGBALLOC].Receipt) AS Receipt,
 (CASE WHEN [Zzzz_vGBALLOC].GBankAllocInfEntryType=1400 THEN -CONVERT(DECIMAL(18,2),dbo.[Zzzz_vGBALLOC].[Check]) ELSE CONVERT(DECIMAL(18,2),dbo.[Zzzz_vGBALLOC].[Check]) END) AS [Check],
 (CASE WHEN [Zzzz_vGBALLOC].GBankAllocInfEntryType=1400 THEN -CONVERT(DECIMAL(18,2),dbo.[Zzzz_vGBALLOC].GST) ELSE CONVERT(DECIMAL(18,2),dbo.[Zzzz_vGBALLOC].GST) END) AS GST,
 LTRIM(RTRIM(dbo.GBAcctI.GBankAcctInfBank)) AS [Bank Account], 
  dbo.GBComm.GBankCommInfDepSlipID, 
 dbo.GBComm.GBankCommInfBankRecID, 
 --(CASE WHEN (GBComm.GBankCommInfBankRecID=-1 OR CONVERT(date,(CASE WHEN GBankCommInfDate <> 0 THEN CONVERT(char(10), CONVERT(date, CONVERT(char(8), GBankCommInfDate)), 110) ELSE '' END))>CTE_GBankDetail.GBankRecoDate) THEN 'Uncleared' ELSE 'Cleared' END) AS ClearedOrNot,
 Case when (dbo.GBComm.GBankCommInfBankRecID = -1) or GBComm.GBankCommInfBankRecID > CTE_GBankDetail.GBankRecInfoRecID or CONVERT(char(10), CONVERT(date, CONVERT(char(8), dbo.GBComm.GBankCommInfDate)), 110)> CTE_GBankDetail.GBankRecoDate then 'Uncleared' else 'Cleared' end as ClearedOrNot,
 dbo.GBComm.GBankCommInfDate
 --, GBAlloc.GBankAllocInfInvNumber AS [Inv#] --roopam change to match report with view
 , [Zzzz_vGBALLOC].GBankAllocInfInvNumber AS [Inv#]
 , (CASE WHEN [Zzzz_vGBALLOC].GBankAllocInfEntryType=1400 THEN 0 ELSE 1 END) AS Entry_Is_Receipt
 --, GBAlloc.MatterID --roopam change to match report with view
 , [Zzzz_vGBALLOC].MatterID
 --, LTRIM(RTRIM(Matter.MatterNum_Per_LOC)) AS [Matter File#]
 , LTRIM(RTRIM(Matter.[Matter File #])) AS [Matter File#]
 , LTRIM(RTRIM(Matter.[Contact First Name])) AS FirstName
 , LTRIM(RTRIM(Matter.[Contact Last Name])) AS LastName
 , LTRIM(RTRIM(Matter.MatterInfoMatterNum)) as MatterNumberOrig
 , CTE_GBankDetail.GBankRecoDate
 ,[Zzzz_vGBALLOC].GBankAllocInfExplanation
 , ActCode.ActivityCodesName
FROM dbo.[Zzzz_vGBALLOC]
--INNER JOIN GBAlloc ON [Zzzz_vGBALLOC].GBankAllocInfAllocID = GBAlloc.GBankAllocInfAllocID AND [Zzzz_vGBALLOC].GBankAllocInfCheckID = GBAlloc.GBankAllocInfCheckID --roopam change to match report with view
INNER JOIN dbo.GBComm ON dbo.[Zzzz_vGBALLOC].GBankAllocInfCheckID = dbo.GBComm.GBankCommInfID
INNER JOIN dbo.GBAcctI ON dbo.GBComm.GBankCommInfAccountID = dbo.GBAcctI.GBankAcctInfBankAccountID
LEFT OUTER JOIN CTE_GBankDetail ON dbo.GBAcctI.GBankAcctInfBankAccountID = CTE_GBankDetail.GBankAcctInfBankAccountID
--LEFT OUTER JOIN dbo.GLAcct ON dbo.[Zzzz_vGBALLOC].FirstGL = dbo.GLAcct.GLAcctID AND dbo.[Zzzz_vGBALLOC].LastGL = dbo.GLAcct.GLAcctID
LEFT OUTER JOIN dbo.GLAcct ON dbo.[Zzzz_vGBALLOC].GL = dbo.GLAcct.GLAcctID 
LEFT OUTER JOIN [dbo].[02_Matter] AS Matter ON Matter.MatterID = [Zzzz_vGBALLOC].MatterID
LEFT OUTER JOIN dbo.ActCode ON dbo.[Zzzz_vGBALLOC].GBankAllocInfActivityID = dbo.ActCode.ActivityCodesID

WHERE 0=0
--AND (CONVERT(date,(CASE WHEN dbo.GBComm.GBankCommInfDate <> 0 THEN CONVERT(char(10), CONVERT(date, CONVERT(char(8), dbo.GBComm.GBankCommInfDate)), 110) ELSE '' END)) > CTE_GBankDetail.GBankRecoDate) OR (dbo.GLAcct.GLAccountType <> 1600)
--AND (dbo.GBComm.GBankCommInfBankRecID = -1)
AND (dbo.GBAcctI.GBankAcctInfStatus = 0)
--AND dbo.GLAcct.GLAccountNickName = '5560' and LTRIM(RTRIM(dbo.GBComm.GBankCommInfCheck)) = '045738'

GO


IF object_ID(N'[dbo].[0029_tabs_TrustBanks]') IS NOT NULL 
           DROP VIEW [dbo].[0029_tabs_TrustBanks]
GO

-- ============================================================================
-- 29. dbo.[0029_tabs_TrustBanks]
-- ============================================================================
CREATE   VIEW dbo.[0029_tabs_TrustBanks] AS
WITH TrustBanksCTE AS (
    SELECT 
        1 AS SourceID,
        '001' AS BANK_ID,
        'Trust Bank Account' AS BANK_NAME,
        'TRUST' AS ACCOUNT_NUM,
        'T' AS BANK_TYPE
)
SELECT * FROM TrustBanksCTE;

GO


IF object_ID(N'[dbo].[29_Operating_Bank_Uncleared_Transactions]') IS NOT NULL 
           DROP VIEW [dbo].[29_Operating_Bank_Uncleared_Transactions]
GO

CREATE   VIEW [dbo].[29_Operating_Bank_Uncleared_Transactions]
AS
WITH CTE_GBankDetail
AS
(
SELECT
 dbo.GBRecInf.GBankRecInfoStatus,
 dbo.GBAcctI.GBankAcctInfBankAccountID,
 dbo.GBAcctI.GBankAcctInfNickName,
 dbo.GBAcctI.GBankAcctInfBank,
  dbo.GLAcct.GLAccountNickName,
 dbo.GLAcct.GLAccountAcctName,
 (CASE WHEN MAX(dbo.GBRecInf.GBankRecInfoEndDate) <> 0 THEN CONVERT(DATE, CONVERT(CHAR(8), MAX(dbo.GBRecInf.GBankRecInfoEndDate))) ELSE '' END) AS GBankRecoDate
 ,max(isnull(dbo.GBRecInf.GBankRecInfoRecID,0)) as GBankRecInfoRecID
FROM dbo.GBAcctI
LEFT OUTER JOIN dbo.GBRecInf ON dbo.GBRecInf.GBankRecInfoAcctID = dbo.GBAcctI.GBankAcctInfBankAccountID
LEFT OUTER JOIN dbo.GLAcct ON dbo.GBAcctI.GBankAcctInfGLAccountID = dbo.GLAcct.GLAcctID
GROUP BY dbo.GBRecInf.GBankRecInfoStatus,
 dbo.GBAcctI.GBankAcctInfBankAccountID,
 dbo.GBAcctI.GBankAcctInfNickName,
 dbo.GBAcctI.GBankAcctInfBank,
  dbo.GLAcct.GLAccountNickName,
 dbo.GLAcct.GLAccountAcctName
HAVING (dbo.GBRecInf.GBankRecInfoStatus)= 0
)
SELECT --DISTINCT --roopam change to match report with view
 
 CONVERT(datetime, CONVERT(char(8), dbo.GBComm.GBankCommInfDate)) AS Date,
 dbo.GLAcct.GLAccountNickName as [CosmoLex COA #],
 LTRIM(RTRIM(dbo.GLAcct.GLAccountAcctName)) AS [COA Description],
 '' AS [Transaction Type],
 (CASE DBO.GBComm.GBankCommInfCashOrCheck WHEN 0 THEN 'None' 
  WHEN 1 THEN 'Cheque' WHEN 2 THEN 'Cash' WHEN 3 THEN 'Credit Card'
  WHEN 4 THEN 'Other' WHEN 5 THEN 'Bank Cheque' WHEN 6 THEN 'Direct Deposit'
  WHEN 7 THEN 'Money Order' WHEN 8 THEN 'Wire' WHEN 9 THEN 'Certified Cheque'
  WHEN 11 THEN 'e-Transfer' WHEN 12 THEN 'Debit'
 WHEN 13 THEN 'ACH/eCheque' WHEN 14 THEN 'PayPal'
 END) as [Transaction Method],
 LTRIM(RTRIM(dbo.GBComm.GBankCommInfCheck)) as [Reference #],
 ISNULL(LTRIM(RTRIM(dbo.GBComm.GBankCommInfPaidTo)), '') AS Payee,
 --ISNULL(dbo.[Zzzz_vGBALLOC].GBankAllocInfExplanation, N'') AS Description,
 LTRIM(RTRIM(CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(dbo.[Zzzz_vGBALLOC].GBankAllocInfExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),dbo.[Zzzz_vGBALLOC].GBankAllocInfExplanation)) ELSE ISNULL(dbo.[Zzzz_vGBALLOC].GBankAllocInfExplanation, ActCode.ActivityCodesName) END)) AS [Memo],
 '' as [Memo2],
 CONVERT(DECIMAL(18,2),dbo.[Zzzz_vGBALLOC].Receipt) +
 (CASE WHEN [Zzzz_vGBALLOC].GBankAllocInfEntryType=1400 THEN -CONVERT(DECIMAL(18,2),dbo.[Zzzz_vGBALLOC].[Check]) ELSE CONVERT(DECIMAL(18,2),dbo.[Zzzz_vGBALLOC].[Check]) END) +
 (CASE WHEN [Zzzz_vGBALLOC].GBankAllocInfEntryType=1400 THEN -CONVERT(DECIMAL(18,2),dbo.[Zzzz_vGBALLOC].GST) ELSE CONVERT(DECIMAL(18,2),dbo.[Zzzz_vGBALLOC].GST) END) AS Amount,
 '' as Balance,
 LTRIM(RTRIM(CTE_GBankDetail.GBankAcctInfNickName))+' - '+LTRIM(RTRIM(CTE_GBankDetail.GBankAcctInfBank)) AS [Bank Name],
  dbo.[Zzzz_vGBALLOC].GBankAllocInfCheckID as [Entry #]
  ,LTRIM(RTRIM(CTE_GBankDetail.GLAccountNickName)) AS [Account#]
,LTRIM(RTRIM(CTE_GBankDetail.GLAccountAcctName)) AS [AccountName],
  CONVERT(DECIMAL(18,2),dbo.[Zzzz_vGBALLOC].openingBalance) AS openingBalance,
 CONVERT(DECIMAL(18,2),dbo.[Zzzz_vGBALLOC].Receipt) AS Receipt,
 (CASE WHEN [Zzzz_vGBALLOC].GBankAllocInfEntryType=1400 THEN -CONVERT(DECIMAL(18,2),dbo.[Zzzz_vGBALLOC].[Check]) ELSE CONVERT(DECIMAL(18,2),dbo.[Zzzz_vGBALLOC].[Check]) END) AS [Check],
 (CASE WHEN [Zzzz_vGBALLOC].GBankAllocInfEntryType=1400 THEN -CONVERT(DECIMAL(18,2),dbo.[Zzzz_vGBALLOC].GST) ELSE CONVERT(DECIMAL(18,2),dbo.[Zzzz_vGBALLOC].GST) END) AS GST,
LTRIM(RTRIM(CTE_GBankDetail.GBankAcctInfNickName))+' - '+LTRIM(RTRIM(CTE_GBankDetail.GBankAcctInfBank)) AS [Bank Account], 
  dbo.GBComm.GBankCommInfDepSlipID, 
 dbo.GBComm.GBankCommInfBankRecID, 
 --(CASE WHEN (GBComm.GBankCommInfBankRecID=-1 OR CONVERT(date,(CASE WHEN GBankCommInfDate <> 0 THEN CONVERT(char(10), CONVERT(date, CONVERT(char(8), GBankCommInfDate)), 110) ELSE '' END))>CTE_GBankDetail.GBankRecoDate) THEN 'Uncleared' ELSE 'Cleared' END) AS ClearedOrNot,
 Case when (dbo.GBComm.GBankCommInfBankRecID = -1) or GBComm.GBankCommInfBankRecID > CTE_GBankDetail.GBankRecInfoRecID or CONVERT(char(10), CONVERT(date, CONVERT(char(8), dbo.GBComm.GBankCommInfDate)), 110)> CTE_GBankDetail.GBankRecoDate then 'Uncleared' else 'Cleared' end as ClearedOrNot,
 dbo.GBComm.GBankCommInfDate
 --, GBAlloc.GBankAllocInfInvNumber AS [Inv#] --roopam change to match report with view
 , [Zzzz_vGBALLOC].GBankAllocInfInvNumber AS [Inv#]
 , (CASE WHEN [Zzzz_vGBALLOC].GBankAllocInfEntryType=1400 THEN 0 ELSE 1 END) AS Entry_Is_Receipt
 --, GBAlloc.MatterID --roopam change to match report with view
 , [Zzzz_vGBALLOC].MatterID
 , LTRIM(RTRIM(Matter.[Matter File #])) AS [Matter File#]
 , LTRIM(RTRIM(Matter.[Contact First Name])) AS FirstName
 , LTRIM(RTRIM(Matter.[Contact Last Name])) AS LastName
 , LTRIM(RTRIM(Matter.MatterInfoMatterNum)) as MatterNumberOrig
FROM dbo.[Zzzz_vGBALLOC]
--INNER JOIN GBAlloc ON [Zzzz_vGBALLOC].GBankAllocInfAllocID = GBAlloc.GBankAllocInfAllocID AND [Zzzz_vGBALLOC].GBankAllocInfCheckID = GBAlloc.GBankAllocInfCheckID --roopam change to match report with view
INNER JOIN dbo.GBComm ON dbo.[Zzzz_vGBALLOC].GBankAllocInfCheckID = dbo.GBComm.GBankCommInfID --and dbo.GBComm.GBankCommInfBankRecID not in ('4294967294')
INNER JOIN dbo.GBAcctI ON dbo.GBComm.GBankCommInfAccountID = dbo.GBAcctI.GBankAcctInfBankAccountID
LEFT OUTER JOIN CTE_GBankDetail ON dbo.GBAcctI.GBankAcctInfBankAccountID = CTE_GBankDetail.GBankAcctInfBankAccountID
LEFT OUTER JOIN dbo.GLAcct ON dbo.[Zzzz_vGBALLOC].GL = dbo.GLAcct.GLAcctID 
LEFT OUTER JOIN [dbo].[02_Matter] AS Matter ON Matter.MatterID = [Zzzz_vGBALLOC].MatterID
LEFT OUTER JOIN dbo.ActCode ON dbo.[Zzzz_vGBALLOC].GBankAllocInfActivityID = dbo.ActCode.ActivityCodesID

WHERE 0=0
and  (dbo.GBComm.GBankCommInfBankRecID = -1) or GBComm.GBankCommInfBankRecID > CTE_GBankDetail.GBankRecInfoRecID or CONVERT(char(10), CONVERT(date, CONVERT(char(8), dbo.GBComm.GBankCommInfDate)), 110)> CTE_GBankDetail.GBankRecoDate
--AND (CONVERT(date,(CASE WHEN dbo.GBComm.GBankCommInfDate <> 0 THEN CONVERT(char(10), CONVERT(date, CONVERT(char(8), dbo.GBComm.GBankCommInfDate)), 110) ELSE '' END)) > CTE_GBankDetail.GBankRecoDate) OR (dbo.GLAcct.GLAccountType <> 1600)
--AND (dbo.GBComm.GBankCommInfBankRecID = -1)
AND (dbo.GBAcctI.GBankAcctInfStatus = 0)

GO


IF object_ID(N'[dbo].[0030_tabs_MatterTrustAccounts]') IS NOT NULL 
           DROP VIEW [dbo].[0030_tabs_MatterTrustAccounts]
GO

-- ============================================================================
-- 30. dbo.[0030_tabs_MatterTrustAccounts]
-- ============================================================================
CREATE   VIEW dbo.[0030_tabs_MatterTrustAccounts] AS
WITH MatterTrustCTE AS (
    SELECT 
        ROW_NUMBER() OVER (ORDER BY m.[Matter-Key (Do not change)])       AS SourceID,
        REPLACE(ISNULL(m.[Matter File #], ''), '-', '.')                  AS CLIENT_ID,
        '001'                                                           AS BANK_ID,
        CAST(ISNULL(m.MatterInfoTrustBal, 0) AS DECIMAL(18,2))          AS CURR_BAL
    FROM dbo.[02_Matter] m
    WHERE ISNULL(m.MatterInfoTrustBal, 0) <> 0
)
SELECT * FROM MatterTrustCTE;

GO


IF object_ID(N'[dbo].[30_Operating_Bank_Reco_Date]') IS NOT NULL 
           DROP VIEW [dbo].[30_Operating_Bank_Reco_Date]
GO

CREATE   VIEW [dbo].[30_Operating_Bank_Reco_Date]
AS
WITH CTE_GBankDetail
AS
(
SELECT
 dbo.GBRecInf.GBankRecInfoStatus,
 dbo.GBAcctI.GBankAcctInfBankAccountID,
 LTRIM(RTRIM(dbo.GBAcctI.GBankAcctInfNickName)) AS [Bank Acct#],
 LTRIM(RTRIM(dbo.GBAcctI.GBankAcctInfBank)) AS GBankAcctInfBank ,
 (CASE WHEN MAX(dbo.GBRecInf.GBankRecInfoEndDate) <> 0 THEN CONVERT(DATE, CONVERT(CHAR(8), MAX(dbo.GBRecInf.GBankRecInfoEndDate))) ELSE '' END) AS GBankRecoDate

FROM dbo.GBAcctI
LEFT OUTER JOIN dbo.GBRecInf ON dbo.GBRecInf.GBankRecInfoAcctID = dbo.GBAcctI.GBankAcctInfBankAccountID

GROUP BY dbo.GBRecInf.GBankRecInfoStatus,
 dbo.GBAcctI.GBankAcctInfBankAccountID,
 dbo.GBAcctI.GBankAcctInfNickName,
 dbo.GBAcctI.GBankAcctInfBank
HAVING (ISNULL(dbo.GBRecInf.GBankRecInfoStatus,0) = 0)
)

SELECT * FROM CTE_GBankDetail

GO


IF object_ID(N'[dbo].[31_COA_List]') IS NOT NULL 
           DROP VIEW [dbo].[31_COA_List]
GO

CREATE   VIEW [dbo].[31_COA_List]
AS
select CASE WHEN GLAccountStatus=1 THEN 'Inactive' else 'Active' end as Status
	  ,GLAccountNickName AS COA_Number
	  ,LTRIM(RTRIM(GLAccountAcctName)) AS COA_Name
	  ,GLAccountType AS TYPE
	  ,CASE WHEN GLAccountType=1000 THEN 'Current Assets' 
			when GLAccountType=2000 then 'Fixed Assets' 
			when GLAccountType=3000 then 'Short Liability' 
			when GLAccountType=3500 then 'Long Liability'
			when GLAccountType=4000 then 'Equity'
			when GLAccountType=5000 then 'Retained'
			when GLAccountType=6000 then 'Income'
			when GLAccountType=7000 then 'Expenses'
			when GLAccountType=8000 then 'Unallocated Income'
	   END as TYPE_Description
		,(select max(GBankAllocInfInvDate) from [dbo].[GBAlloc] where [dbo].[GBAlloc].GBankAllocInfGLID=gl.GLAcctID) AS Last_Trans_Date
		,(SELECT MAX(TBankAcctInfLastMarkedRcpt) FROM TBAcctI where TBAcctI.TBankAcctInfGLAccountID=gl.GLAcctID) as last_TD
		--,ISNULL((select max(GBankAllocInfInvDate) from [dbo].[GBAlloc] where [dbo].[GBAlloc].GBankAllocInfGLID=gl.GLAcctID) ,(SELECT MAX(TBankAcctInfLastMarkedRcpt),GL.GLAcctID as [GL Account ID] FROM TBAcctI where TBAcctI.TBankAcctInfGLAccountID=gl.GLAcctID)) AS Last_Trans_Date1
		--,ISNULL((SELECT MAX(GBankAllocInfInvDate) FROM dbo.GBAlloc WHERE GBankAllocInfGLID = gl.GLAcctID), (SELECT MAX(TBankAcctInfLastMarkedRcpt) FROM TBAcctI WHERE TBankAcctInfGLAccountID = gl.GLAcctID)) AS Last_Trans_Date1
	  from [dbo].[GLAcct] as GL
ORDER BY  GLAccountNickName OFFSET 0 ROWS

GO


IF object_ID(N'[dbo].[32_All_Journal_Entries]') IS NOT NULL 
           DROP VIEW [dbo].[32_All_Journal_Entries]
GO

CREATE   VIEW [dbo].[32_All_Journal_Entries]
AS 
SELECT GE.GJEntryDate AS [Date]
, GE.GJEntryExpl AS Explanation
, GE.GJEntryID AS [Entry#]
, GE.GJEntryRef AS Reference
, GL.GLAccountNickName AS [Acct#]
, GL.GLAccountAcctName AS [G/L Account Name]
, (CASE WHEN GA.GJAllocationAmount>0 THEN GA.GJAllocationAmount ELSE 0 END) AS Debit
, ABS(CASE WHEN GA.GJAllocationAmount<0 THEN GA.GJAllocationAmount ELSE 0 END) AS Credit
, '' AS [User Name]

FROM GJEntry AS GE
INNER JOIN TranIDX AS TI ON GE.GJEntryID = TI.TranIndexSequenceID
LEFT OUTER JOIN GJAlloc AS GA ON GE.GJEntryID = GA.GJAllocationGJID
--LEFT OUTER JOIN (SELECT *, CONVERT(DECIMAL(18,2),SUM(GJAllocationAmount) OVER(PARTITION BY GJAllocationGJID)) AS Total
--				 FROM GJAlloc) AS GA ON GE.GJEntryID = GA.GJAllocationGJID --AND GA.Total<>CONVERT(DECIMAL(18,2),0)
LEFT OUTER JOIN GLAcct AS GL ON GL.GLAcctID = GA.GLAcctID

WHERE 0=0
AND GE.GJEntryStatus<>2
AND GA.GJAllocationStatus<>2
AND TI.TranIndexStatus=0
--AND GE.GJEntryID=2981


GO


IF object_ID(N'[dbo].[33_AR_and_Pymnt_Cutoff]') IS NOT NULL 
           DROP VIEW [dbo].[33_AR_and_Pymnt_Cutoff]
GO

CREATE   VIEW [dbo].[33_AR_and_Pymnt_Cutoff]
AS

SELECT DISTINCT ARInv.MatterID
, LTRIM(RTRIM(Matter.MatterNum_Per_LOC)) AS MatterNum_Per_LOC
, ARInv.ARInvoiceDate
, ARInv.ARInvoiceInvNumber
, CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceFees,0)) + CONVERT(DECIMAL(18,2),ISNULL(ARLwySpl.FeeSpltAmt,0)) AS Fees
, CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceDisbs,0)) + CONVERT(DECIMAL(18,2),ISNULL(ARLwySpl.DisbSpltAmt,0)) AS Disbs
, CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceSalesTaxFees,0)) AS [ST Fees]
, CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceSalesTaxDisbs,0)) AS [ST Disbs]
, CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceGSTFees,0)) AS [GST Fees]
, CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceGSTDisbs,0)) AS [GST Disbs]
, LTRIM(RTRIM(FeeLwyr.LawInfNickName)) AS [Lwyr]
, CONVERT(DECIMAL(18,2),ISNULL(Split_Lawyr_Info.ARLawyerSplitAmount,0)) AS Amount
, CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceInterestRate,0)) AS [Int Due]
, CONVERT(DECIMAL(18,2),ISNULL(GBRcptA.GBankARRcptAllocAmount,0)) AS Paid
, CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceFees,0)) + CONVERT(DECIMAL(18,2),ISNULL(ARLwySpl.FeeSpltAmt,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceDisbs,0)) + CONVERT(DECIMAL(18,2),ISNULL(ARLwySpl.DisbSpltAmt,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceSalesTaxFees,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceSalesTaxDisbs,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceGSTFees,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceGSTDisbs,0)) AS Billed
, CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceFees,0)) + CONVERT(DECIMAL(18,2),ISNULL(ARLwySpl.FeeSpltAmt,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceDisbs,0)) + CONVERT(DECIMAL(18,2),ISNULL(ARLwySpl.DisbSpltAmt,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceSalesTaxFees,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceSalesTaxDisbs,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceGSTFees,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceGSTDisbs,0))
 - CONVERT(DECIMAL(18,2),ISNULL(GBRcptA.GBankARRcptAllocAmount,0)) AS Outstanding

FROM ARInv
INNER JOIN (SELECT ARLwySpl.InvoiceID, ARLwySpl.ARLawyerSplitLawyerID, SUM(ARLwySpl.ARLawyerSplitAmount) AS ARLawyerSplitAmount FROM ARLwySpl WHERE ARLwySpl.ARLawyerSplitStatus=0 GROUP BY ARLwySpl.InvoiceID, ARLwySpl.ARLawyerSplitLawyerID) AS Split_Lawyr_Info ON ARInv.InvoiceID = Split_Lawyr_Info.InvoiceID
INNER JOIN LawInf AS FeeLwyr ON Split_Lawyr_Info.ARLawyerSplitLawyerID = FeeLwyr.LawyerID
LEFT OUTER JOIN [02_Matter] AS Matter ON Matter.MatterID = ARInv.MatterID
LEFT OUTER JOIN (SELECT ARLwySpl.InvoiceID, SUM(CASE WHEN ISNULL(ARLwySpl.ARLawyerSplitLawyerID,0)<>0 THEN ISNULL(ARLwySpl.ARLawyerSplitAmount,0) ELSE 0 END) AS FeeSpltAmt, SUM(CASE WHEN ISNULL(ARLwySpl.ARLawyerSplitLawyerID,0)=0 THEN ISNULL(ARLwySpl.ARLawyerSplitAmount,0) ELSE 0 END) AS DisbSpltAmt 
FROM ARLwySpl 
WHERE ARLwySpl.ARLawyerSplitStatus=0 
AND ISNULL(ARLwySpl.WOID,0)<>0 
AND ISNULL(ARLwySpl.ARLawyerSplitDate,0)<>0 
AND ARLwySpl.ARLawyerSplitDate<=CONCAT(YEAR(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1)), RIGHT(CONCAT('00',MONTH(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1))),2), RIGHT(CONCAT('00',DAY(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1))),2))
GROUP BY ARLwySpl.InvoiceID
) AS ARLwySpl ON ARInv.InvoiceID = ARLwySpl.InvoiceID 
LEFT OUTER JOIN LawInf ON ARInv.ARInvoiceCollLwyrID = LawInf.LawyerID
LEFT OUTER JOIN (SELECT GBankARRcptAllocInvID, SUM(CONVERT(DECIMAL(18,2),ISNULL(GBankARRcptAllocAmount,0))) AS GBankARRcptAllocAmount FROM GBRcptA WHERE ISNULL(GBRcptA.GBankARRcptAllocStatus,0)=0 AND ((GBRcptA.GBankARRcptAllocPRID BETWEEN 1 AND 6) OR GBRcptA.GBankARRcptAllocPRID>=263) AND GBRcptA.GBankARRcptAllocDate<=CONCAT(YEAR(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1)), RIGHT(CONCAT('00',MONTH(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1))),2), RIGHT(CONCAT('00',DAY(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1))),2)) GROUP BY GBankARRcptAllocInvID) AS GBRcptA ON GBRcptA.GBankARRcptAllocInvID = ARInv.InvoiceID

WHERE 0=0
AND ISNULL(ARInv.ARInvoiceStatus,0)=0
AND ARInv.ARInvoiceDate<=CONCAT(YEAR(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1)), RIGHT(CONCAT('00',MONTH(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1))),2), RIGHT(CONCAT('00',DAY(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1))),2))

AND CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceFees,0)) + CONVERT(DECIMAL(18,2),ISNULL(ARLwySpl.FeeSpltAmt,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceDisbs,0)) + CONVERT(DECIMAL(18,2),ISNULL(ARLwySpl.DisbSpltAmt,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceSalesTaxFees,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceSalesTaxDisbs,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceGSTFees,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceGSTDisbs,0))
 - CONVERT(DECIMAL(18,2),ISNULL(GBRcptA.GBankARRcptAllocAmount,0)) <> CONVERT(DECIMAL(18,2),0)
 

GO


IF object_ID(N'[dbo].[34_AR_as_on_date_Pymnt_Cutoff]') IS NOT NULL 
           DROP VIEW [dbo].[34_AR_as_on_date_Pymnt_Cutoff]
GO

CREATE   VIEW [dbo].[34_AR_as_on_date_Pymnt_Cutoff]
AS
SELECT DISTINCT ARInv.MatterID
, LTRIM(RTRIM(Matter.MatterNum_Per_LOC)) AS MatterNum_Per_LOC
, ARInv.ARInvoiceDate
, ARInv.ARInvoiceInvNumber
, CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceFees,0)) + CONVERT(DECIMAL(18,2),ISNULL(ARLwySpl.FeeSpltAmt,0)) AS Fees
, CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceDisbs,0)) + CONVERT(DECIMAL(18,2),ISNULL(ARLwySpl.DisbSpltAmt,0)) AS Disbs
, CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceSalesTaxFees,0)) AS [ST Fees]
, CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceSalesTaxDisbs,0)) AS [ST Disbs]
, CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceGSTFees,0)) AS [GST Fees]
, CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceGSTDisbs,0)) AS [GST Disbs]
, LTRIM(RTRIM(FeeLwyr.LawInfNickName)) AS [Lwyr]
, CONVERT(DECIMAL(18,2),ISNULL(Split_Lawyr_Info.ARLawyerSplitAmount,0)) AS Amount
, CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceInterestRate,0)) AS [Int Due]
, CONVERT(DECIMAL(18,2),ISNULL(GBRcptA.GBankARRcptAllocAmount,0)) AS Paid
, CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceFees,0)) + CONVERT(DECIMAL(18,2),ISNULL(ARLwySpl.FeeSpltAmt,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceDisbs,0)) + CONVERT(DECIMAL(18,2),ISNULL(ARLwySpl.DisbSpltAmt,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceSalesTaxFees,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceSalesTaxDisbs,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceGSTFees,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceGSTDisbs,0)) AS Billed
, CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceFees,0)) + CONVERT(DECIMAL(18,2),ISNULL(ARLwySpl.FeeSpltAmt,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceDisbs,0)) + CONVERT(DECIMAL(18,2),ISNULL(ARLwySpl.DisbSpltAmt,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceSalesTaxFees,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceSalesTaxDisbs,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceGSTFees,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceGSTDisbs,0))
 - CONVERT(DECIMAL(18,2),ISNULL(GBRcptA.GBankARRcptAllocAmount,0)) AS Outstanding

FROM ARInv
INNER JOIN (SELECT InvoiceID, ARLawyerSplitLawyerID, SUM(ARLawyerSplitAmount) AS ARLawyerSplitAmount FROM ARLwySpl WHERE ARLawyerSplitStatus=0 GROUP BY InvoiceID, ARLawyerSplitLawyerID) AS Split_Lawyr_Info ON ARInv.InvoiceID = Split_Lawyr_Info.InvoiceID
INNER JOIN LawInf AS FeeLwyr ON Split_Lawyr_Info.ARLawyerSplitLawyerID = FeeLwyr.LawyerID
LEFT OUTER JOIN [02_Matter] AS Matter ON Matter.MatterID = ARInv.MatterID
LEFT OUTER JOIN (SELECT InvoiceID, SUM(CASE WHEN ISNULL(ARLawyerSplitLawyerID,0)<>0 THEN ISNULL(ARLawyerSplitAmount,0) ELSE 0 END) AS FeeSpltAmt, SUM(CASE WHEN ISNULL(ARLawyerSplitLawyerID,0)=0 THEN ISNULL(ARLawyerSplitAmount,0) ELSE 0 END) AS DisbSpltAmt FROM ARLwySpl WHERE ARLawyerSplitStatus=0 AND ISNULL(WOID,0)<>0 AND ISNULL(ARLawyerSplitDate,0)<>0 GROUP BY InvoiceID) AS ARLwySpl ON ARInv.InvoiceID = ARLwySpl.InvoiceID 
LEFT OUTER JOIN LawInf ON ARInv.ARInvoiceCollLwyrID = LawInf.LawyerID
LEFT OUTER JOIN (SELECT GBankARRcptAllocInvID, SUM(CONVERT(DECIMAL(18,2),ISNULL(GBankARRcptAllocAmount,0))) AS GBankARRcptAllocAmount FROM GBRcptA WHERE ISNULL(GBRcptA.GBankARRcptAllocStatus,0)=0 AND ((GBRcptA.GBankARRcptAllocPRID BETWEEN 1 AND 6) OR GBRcptA.GBankARRcptAllocPRID>=263) AND GBRcptA.GBankARRcptAllocDate<=CONCAT(YEAR(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1)), RIGHT(CONCAT('00',MONTH(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1))),2), RIGHT(CONCAT('00',DAY(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1))),2)) GROUP BY GBankARRcptAllocInvID) AS GBRcptA ON GBRcptA.GBankARRcptAllocInvID = ARInv.InvoiceID

WHERE 0=0
AND ISNULL(ARInv.ARInvoiceStatus,0)=0

AND CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceFees,0)) + CONVERT(DECIMAL(18,2),ISNULL(ARLwySpl.FeeSpltAmt,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceDisbs,0)) + CONVERT(DECIMAL(18,2),ISNULL(ARLwySpl.DisbSpltAmt,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceSalesTaxFees,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceSalesTaxDisbs,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceGSTFees,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceGSTDisbs,0))
 - CONVERT(DECIMAL(18,2),ISNULL(GBRcptA.GBankARRcptAllocAmount,0)) <> CONVERT(DECIMAL(18,2),0)

GO


IF object_ID(N'[dbo].[35_Static_AR_and_Pymnt_Cutoff]') IS NOT NULL 
           DROP VIEW [dbo].[35_Static_AR_and_Pymnt_Cutoff]
GO


CREATE     VIEW [dbo].[35_Static_AR_and_Pymnt_Cutoff]
AS
SELECT DISTINCT ARInv.MatterID
, LTRIM(RTRIM(Matter.MatterNum_Per_LOC)) AS MatterNum_Per_LOC
, ARInv.ARInvoiceDate
, ARInv.ARInvoiceInvNumber
, CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceFees,0)) + CONVERT(DECIMAL(18,2),ISNULL(ARLwySpl.FeeSpltAmt,0)) AS Fees
, CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceDisbs,0)) + CONVERT(DECIMAL(18,2),ISNULL(ARLwySpl.DisbSpltAmt,0)) AS Disbs
, CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceSalesTaxFees,0)) AS [ST Fees]
, CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceSalesTaxDisbs,0)) AS [ST Disbs]
, CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceGSTFees,0)) AS [GST Fees]
, CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceGSTDisbs,0)) AS [GST Disbs]
, LTRIM(RTRIM(FeeLwyr.LawInfNickName)) AS [Lwyr]
, CONVERT(DECIMAL(18,2),ISNULL(Split_Lawyr_Info.ARLawyerSplitAmount,0)) AS Amount
, CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceInterestRate,0)) AS [Int Due]
, CONVERT(DECIMAL(18,2),ISNULL(GBRcptA.GBankARRcptAllocAmount,0)) AS Paid
, CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceFees,0)) + CONVERT(DECIMAL(18,2),ISNULL(ARLwySpl.FeeSpltAmt,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceDisbs,0)) + CONVERT(DECIMAL(18,2),ISNULL(ARLwySpl.DisbSpltAmt,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceSalesTaxFees,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceSalesTaxDisbs,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceGSTFees,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceGSTDisbs,0)) AS Billed
, CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceFees,0)) + CONVERT(DECIMAL(18,2),ISNULL(ARLwySpl.FeeSpltAmt,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceDisbs,0)) + CONVERT(DECIMAL(18,2),ISNULL(ARLwySpl.DisbSpltAmt,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceSalesTaxFees,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceSalesTaxDisbs,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceGSTFees,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceGSTDisbs,0))
 - CONVERT(DECIMAL(18,2),ISNULL(GBRcptA.GBankARRcptAllocAmount,0)) AS Outstanding

FROM ARInv
INNER JOIN (SELECT InvoiceID, ARLawyerSplitLawyerID, SUM(ARLawyerSplitAmount) AS ARLawyerSplitAmount FROM ARLwySpl WHERE ARLawyerSplitStatus=0 GROUP BY InvoiceID, ARLawyerSplitLawyerID) AS Split_Lawyr_Info ON ARInv.InvoiceID = Split_Lawyr_Info.InvoiceID
INNER JOIN LawInf AS FeeLwyr ON Split_Lawyr_Info.ARLawyerSplitLawyerID = FeeLwyr.LawyerID
LEFT OUTER JOIN [02_Matter] AS Matter ON Matter.MatterID = ARInv.MatterID
LEFT OUTER JOIN (SELECT InvoiceID, SUM(CASE WHEN ISNULL(ARLawyerSplitLawyerID,0)<>0 THEN ISNULL(ARLawyerSplitAmount,0) ELSE 0 END) AS FeeSpltAmt, SUM(CASE WHEN ISNULL(ARLawyerSplitLawyerID,0)=0 THEN ISNULL(ARLawyerSplitAmount,0) ELSE 0 END) AS DisbSpltAmt FROM ARLwySpl WHERE ARLawyerSplitStatus=0 AND ISNULL(WOID,0)<>0 AND ISNULL(ARLawyerSplitDate,0)<>0 GROUP BY InvoiceID) AS ARLwySpl ON ARInv.InvoiceID = ARLwySpl.InvoiceID 
LEFT OUTER JOIN LawInf ON ARInv.ARInvoiceCollLwyrID = LawInf.LawyerID
LEFT OUTER JOIN (SELECT GBankARRcptAllocInvID, SUM(CONVERT(DECIMAL(18,2),ISNULL(GBankARRcptAllocAmount,0))) AS GBankARRcptAllocAmount FROM GBRcptA WHERE ISNULL(GBRcptA.GBankARRcptAllocStatus,0)=0 AND ((GBRcptA.GBankARRcptAllocPRID BETWEEN 1 AND 6) OR GBRcptA.GBankARRcptAllocPRID>=263) AND GBRcptA.GBankARRcptAllocDate<=19900101 GROUP BY GBankARRcptAllocInvID) AS GBRcptA ON GBRcptA.GBankARRcptAllocInvID = ARInv.InvoiceID

WHERE 0=0
AND ISNULL(ARInv.ARInvoiceStatus,0)=0
AND ARInv.ARInvoiceDate<=20250131

AND CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceFees,0)) + CONVERT(DECIMAL(18,2),ISNULL(ARLwySpl.FeeSpltAmt,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceDisbs,0)) + CONVERT(DECIMAL(18,2),ISNULL(ARLwySpl.DisbSpltAmt,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceSalesTaxFees,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceSalesTaxDisbs,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceGSTFees,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceGSTDisbs,0))
 - CONVERT(DECIMAL(18,2),ISNULL(GBRcptA.GBankARRcptAllocAmount,0)) <> CONVERT(DECIMAL(18,2),0)


GO


IF object_ID(N'[dbo].[36_Static_AR_as_on_date_but_Pymnt_Cutoff]') IS NOT NULL 
           DROP VIEW [dbo].[36_Static_AR_as_on_date_but_Pymnt_Cutoff]
GO


CREATE     VIEW [dbo].[36_Static_AR_as_on_date_but_Pymnt_Cutoff]
AS
SELECT DISTINCT ARInv.MatterID
, LTRIM(RTRIM(Matter.MatterNum_Per_LOC)) AS MatterNum_Per_LOC
, ARInv.ARInvoiceDate
, ARInv.ARInvoiceInvNumber
, CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceFees,0)) + CONVERT(DECIMAL(18,2),ISNULL(ARLwySpl.FeeSpltAmt,0)) AS Fees
, CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceDisbs,0)) + CONVERT(DECIMAL(18,2),ISNULL(ARLwySpl.DisbSpltAmt,0)) AS Disbs
, CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceSalesTaxFees,0)) AS [ST Fees]
, CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceSalesTaxDisbs,0)) AS [ST Disbs]
, CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceGSTFees,0)) AS [GST Fees]
, CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceGSTDisbs,0)) AS [GST Disbs]
, LTRIM(RTRIM(FeeLwyr.LawInfNickName)) AS [Lwyr]
, CONVERT(DECIMAL(18,2),ISNULL(Split_Lawyr_Info.ARLawyerSplitAmount,0)) AS Amount
, CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceInterestRate,0)) AS [Int Due]
, CONVERT(DECIMAL(18,2),ISNULL(GBRcptA.GBankARRcptAllocAmount,0)) AS Paid
, CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceFees,0)) + CONVERT(DECIMAL(18,2),ISNULL(ARLwySpl.FeeSpltAmt,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceDisbs,0)) + CONVERT(DECIMAL(18,2),ISNULL(ARLwySpl.DisbSpltAmt,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceSalesTaxFees,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceSalesTaxDisbs,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceGSTFees,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceGSTDisbs,0)) AS Billed
, CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceFees,0)) + CONVERT(DECIMAL(18,2),ISNULL(ARLwySpl.FeeSpltAmt,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceDisbs,0)) + CONVERT(DECIMAL(18,2),ISNULL(ARLwySpl.DisbSpltAmt,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceSalesTaxFees,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceSalesTaxDisbs,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceGSTFees,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceGSTDisbs,0))
 - CONVERT(DECIMAL(18,2),ISNULL(GBRcptA.GBankARRcptAllocAmount,0)) AS Outstanding

FROM ARInv
INNER JOIN (SELECT InvoiceID, ARLawyerSplitLawyerID, SUM(ARLawyerSplitAmount) AS ARLawyerSplitAmount FROM ARLwySpl WHERE ARLawyerSplitStatus=0 GROUP BY InvoiceID, ARLawyerSplitLawyerID) AS Split_Lawyr_Info ON ARInv.InvoiceID = Split_Lawyr_Info.InvoiceID
INNER JOIN LawInf AS FeeLwyr ON Split_Lawyr_Info.ARLawyerSplitLawyerID = FeeLwyr.LawyerID
LEFT OUTER JOIN [02_Matter] AS Matter ON Matter.MatterID = ARInv.MatterID
LEFT OUTER JOIN (SELECT InvoiceID, SUM(CASE WHEN ISNULL(ARLawyerSplitLawyerID,0)<>0 THEN ISNULL(ARLawyerSplitAmount,0) ELSE 0 END) AS FeeSpltAmt, SUM(CASE WHEN ISNULL(ARLawyerSplitLawyerID,0)=0 THEN ISNULL(ARLawyerSplitAmount,0) ELSE 0 END) AS DisbSpltAmt FROM ARLwySpl WHERE ARLawyerSplitStatus=0 AND ISNULL(WOID,0)<>0 AND ISNULL(ARLawyerSplitDate,0)<>0 GROUP BY InvoiceID) AS ARLwySpl ON ARInv.InvoiceID = ARLwySpl.InvoiceID 
LEFT OUTER JOIN LawInf ON ARInv.ARInvoiceCollLwyrID = LawInf.LawyerID
LEFT OUTER JOIN (SELECT GBankARRcptAllocInvID, SUM(CONVERT(DECIMAL(18,2),ISNULL(GBankARRcptAllocAmount,0))) AS GBankARRcptAllocAmount FROM GBRcptA WHERE ISNULL(GBRcptA.GBankARRcptAllocStatus,0)=0 AND ((GBRcptA.GBankARRcptAllocPRID BETWEEN 1 AND 6) OR GBRcptA.GBankARRcptAllocPRID>=263) AND GBRcptA.GBankARRcptAllocDate<=20250131 GROUP BY GBankARRcptAllocInvID) AS GBRcptA ON GBRcptA.GBankARRcptAllocInvID = ARInv.InvoiceID

WHERE 0=0
AND ISNULL(ARInv.ARInvoiceStatus,0)=0

AND CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceFees,0)) + CONVERT(DECIMAL(18,2),ISNULL(ARLwySpl.FeeSpltAmt,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceDisbs,0)) + CONVERT(DECIMAL(18,2),ISNULL(ARLwySpl.DisbSpltAmt,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceSalesTaxFees,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceSalesTaxDisbs,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceGSTFees,0))
 + CONVERT(DECIMAL(18,2),ISNULL(ARInv.ARInvoiceGSTDisbs,0))
 - CONVERT(DECIMAL(18,2),ISNULL(GBRcptA.GBankARRcptAllocAmount,0)) <> CONVERT(DECIMAL(18,2),0)


GO


IF object_ID(N'[dbo].[37_All_InvoiceBreakdown]') IS NOT NULL 
           DROP VIEW [dbo].[37_All_InvoiceBreakdown]
GO

CREATE   VIEW [dbo].[37_All_InvoiceBreakdown]
AS

WITH CTE_AfterCutoff_WO_Entries AS
(
SELECT DISTINCT TimeEnt.EntryID --, 'T' AS EntryType
FROM TimeEnt  
INNER JOIN TranIDX ON dbo.TimeEnt.EntryID = TranIDX.TranIndexSequenceID  
INNER JOIN MattInf ON TimeEnt.MatterID = MattInf.MatterID  
INNER JOIN ARInv ON TimeEnt.TimeEntryInvID = ARInv.InvoiceID  
  
WHERE 0=0  
AND dbo.TranIDX.TranIndexStatus = 0  
AND TimeEnt.TimeEntryInvID<>0 
AND TranIDX.TranIndexEntryType IN (801,803,998,999)
AND TimeEnt.TimeEntryDate>CONCAT(YEAR(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1)), RIGHT(CONCAT('00',MONTH(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1))),2), RIGHT(CONCAT('00',DAY(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1))),2))
)

SELECT (CASE WHEN TranIDX.TranIndexEntryType IN (1,2,3,200,300) THEN 'Time' 
			 WHEN TranIDX.TranIndexEntryType IN (301,400) THEN 'Time GST'
			 WHEN TranIDX.TranIndexEntryType IN (302,401) THEN 'Time STax'
			 WHEN TranIDX.TranIndexEntryType IN (998,999) THEN 'Time Writeoff'
			 WHEN TranIDX.TranIndexEntryType=803 THEN 'Time GST Writeoff'
			 WHEN TranIDX.TranIndexEntryType=801 THEN 'Time STax Writeoff'
END) AS [Type]
, '' AS [Hard/Soft]
, TimeEnt.EntryID
, TimeEnt.LawyerID
, LTRIM(RTRIM(LawInf.LawInfLawyerName)) AS LawyerName
, TimeEnt.MatterID AS [Matter-Key]
, LTRIM(RTRIM(CASE WHEN (dbo.MATTINF.MatterInfoStatus = 0) THEN dbo.MATTINF.MatterInfoMatterNum ELSE SUBSTRING(dbo.MATTINF.MatterInfoMatterNum, 3, 15) END)) AS [MatterFile#]
, TimeEnt.TimeEntryInvID AS InvoiceID
, TimeEnt.TimeEntryInvNumber AS [Invoice#]
, TimeEnt.TimeEntryDate AS EntryDate
--, TimeEnt.TimeEntryInvDate AS InvoiceDate
, ISNULL(ARInv.ARInvoiceDate,TimeEnt.TimeEntryInvDate) AS InvoiceDate
, CONVERT(DECIMAL(18,2),TimeEnt.TimeEntryAmount) AS Amount
, LTRIM(RTRIM(CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(TimeEnt.TimeEntryExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),TimeEnt.TimeEntryExplanation)) ELSE ISNULL(TimeEnt.TimeEntryExplanation, ActCode.ActivityCodesName) END)) AS [Description]
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesNickname)), N'') AS ActivityCode
, ISNULL(LTRIM(RTRIM(dbo.TaskList.TaskListNickName)), N'') AS TaskListCode
, CONVERT(DECIMAL(18, 2),CASE WHEN --(TaskList.TaskListCategory = 1) AND  --commented to get the Hours/Quantity values
	(LEN(TimeEnt.TimeEntryActualHours) <> 10) THEN CAST(TimeEnt.TimeEntryActualHours / 3600.0 AS decimal(18, 6)) ELSE 0 END) AS [Hours/Quantity]
, CONVERT(DECIMAL(18, 2),TimeEnt.TimeEntryActualRate) AS [Rate/Price]
, TimeEnt.TimeEntryHoldFlag AS HoldFlag
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesName)), N'') AS ActivityCodesName
, ISNULL(LTRIM(RTRIM(dbo.TaskList.TaskListName)), N'') AS TaskListName
, CONVERT(NVARCHAR(500),'') AS Type_Of_TransactionLevy
, LTRIM(RTRIM(MattInf.MatterInfoMatterNum)) as MatterNumberOrig
, (CASE WHEN ACWO.EntryID IS NOT NULL THEN 1 ELSE 0 END) AS Is_AfterCutoffWOEntry
FROM TimeEnt
INNER JOIN TranIDX ON dbo.TimeEnt.EntryID = TranIDX.TranIndexSequenceID
INNER JOIN MattInf ON TimeEnt.MatterID = MattInf.MatterID
INNER JOIN ARInv ON TimeEnt.TimeEntryInvID = ARInv.InvoiceID
LEFT OUTER JOIN LawInf ON LawInf.LawyerID = TimeEnt.LawyerID
LEFT OUTER JOIN ActCode ON TimeEnt.TimeEntryActivity = ActCode.ActivityCodesID
LEFT OUTER JOIN TaskList ON TimeEnt.AreaOfLawID = TaskList.TaskListID
LEFT OUTER JOIN CTE_AfterCutoff_WO_Entries AS ACWO ON ACWO.EntryID = TimeEnt.EntryID

WHERE 0=0
AND dbo.TranIDX.TranIndexStatus = 0
AND TimeEnt.TimeEntryInvID<>0
AND TranIDX.TranIndexEntryType IN (1,2,3,200,300,301,400,302,401,998,999,803,801)

UNION ALL

SELECT (CASE WHEN GBankAllocInfEntryType IN (1400,1600,1650,6500,2000,2001) THEN 'Expense' --- 2000,2001 are For Transaction Levy Records
			 WHEN GBankAllocInfEntryType=1700 THEN 'Expense GST' 
			 WHEN GBankAllocInfEntryType=1701 THEN 'Expense STax' 
			 WHEN GBankAllocInfEntryType IN (1898,1899) THEN 'Expense Writeoff'
			 WHEN GBankAllocInfEntryType=1803 THEN 'Expense GST Writeoff' 
			 WHEN GBankAllocInfEntryType IN (1801,1802) THEN 'Expense STax Writeoff' 
			 WHEN GBankAllocInfEntryType=2002 THEN 'Expense Admin Fee' END
		) AS [Type]
, CASE WHEN (GBankAllocInfEntryType = 1600) THEN 'Soft' ELSE 'Hard' END AS [Hard/Soft]
, GBAlloc.GBankAllocInfAllocID AS EntryID
, '' AS LawyerID
, '' AS LawyerName
, GBAlloc.MatterID AS [Matter-Key]
, LTRIM(RTRIM(CASE WHEN (dbo.MATTINF.MatterInfoStatus = 0) THEN dbo.MATTINF.MatterInfoMatterNum ELSE SUBSTRING(dbo.MATTINF.MatterInfoMatterNum, 3, 15) END)) AS [MatterFile#]
, GBAlloc.GBankAllocInfInvID AS InvoiceID
, GBAlloc.GBankAllocInfInvNumber AS [Invoice#]
, TranIDX.TranIndexDate AS EntryDate
, ISNULL(ARInv.ARInvoiceDate,GBAlloc.GBankAllocInfInvDate) AS InvoiceDate
, CONVERT(DECIMAL(18,2),GBAlloc.GBankAllocInfAmount) AS Amount
, LTRIM(RTRIM(CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(GBAlloc.GBankAllocInfExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),GBAlloc.GBankAllocInfExplanation)) ELSE ISNULL(GBAlloc.GBankAllocInfExplanation, ActCode.ActivityCodesName) END)) AS [Description]
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesNickname)), N'') AS ActivityCode
, '' AS TaskListCode
, CONVERT(DECIMAL(18,2),CASE WHEN (GBAlloc.GBankAllocInfQuantity = 0) THEN 1 ELSE GBAlloc.GBankAllocInfQuantity END) AS [Hours/Quantity]
, CONVERT(DECIMAL(18,2),CASE WHEN (GBAlloc.GBankAllocInfRate = 0) THEN GBAlloc.GBankAllocInfAmount ELSE GBAlloc.GBankAllocInfRate END) AS [Rate/Price]
, GBAlloc.GBankAllocInfHoldFlag AS HoldFlag
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesName)), N'') AS ActivityCodesName
, '' AS TaskListName
, CONVERT(NVARCHAR(500),ISNULL((CASE WHEN GBankAllocInfEntryType=2000 THEN 'Real Estate' WHEN GBankAllocInfEntryType=2001 THEN 'Civil Litigation' END),'')) AS Type_Of_TransactionLevy
, LTRIM(RTRIM(MattInf.MatterInfoMatterNum)) as MatterNumberOrig
, 0 AS Is_AfterCutoffWOEntry

FROM GBAlloc
INNER JOIN dbo.TranIDX ON dbo.TranIDX.TranIndexSequenceID = dbo.GBAlloc.GBankAllocInfAllocID
INNER JOIN MattInf ON GBAlloc.MatterID = MattInf.MatterID
INNER JOIN ARInv ON GBAlloc.GBankAllocInfInvID = ARInv.InvoiceID
LEFT OUTER JOIN ActCode ON GBAlloc.GBankAllocInfActivityID = ActCode.ActivityCodesID

WHERE 0=0
AND GBankAllocInfStatus=0
AND GBankAllocInfInvNumber<>0
AND GBankAllocInfEntryType IN (1400,1600,1650,6500,2000,2001,2002,1700,1701,1898,1899,1803,1801,1802)


GO


IF object_ID(N'[dbo].[38_All_Invoices_WriteOff]') IS NOT NULL 
           DROP VIEW [dbo].[38_All_Invoices_WriteOff]
GO

CREATE   VIEW [dbo].[38_All_Invoices_WriteOff]
AS
SELECT LTRIM(RTRIM(vIB.MatterFile#)) AS [Matter-Key]
,vIB.InvoiceID
, vIB.Invoice# AS [Invoice Number]
, vIB.InvoiceDate AS [Invoice Date]
, LTRIM(RTRIM((CASE WHEN ISNULL(matter.[Contact Last Name],'')<>'' THEN matter.[Contact Last Name] + ', ' ELSE '' END) + matter.[Contact First Name])) AS [Client Name]
, LTRIM(RTRIM(matter.[Matter Name])) AS [Matter Name]
, (CASE WHEN vIB.[Type] IN ('Time', 'Time Writeoff') THEN 'Fee' 
		WHEN vIB.[Type] IN ('Time GST Writeoff') THEN 'Tax1OnFee'
		WHEN vIB.[Type] IN ('Time STax Writeoff') THEN 'Tax2OnFee'
		WHEN vIB.[Type] IN ('Expense', 'Expense Writeoff') THEN 'InhouseReimbursedExpense_4250' 
		WHEN vIB.[Type] IN ('Expense GST Writeoff') THEN 'Tax1OnSoftCost'
		WHEN vIB.[Type] IN ('Expense STax Writeoff') THEN 'Tax2OnSoftCost'
		ELSE vIB.[Type] END) AS [Chart Of Account]
, vIB.EntryDate AS [Change Date]
, LTRIM(RTRIM(vIB.Description)) AS Note
, vIB.Amount AS [Change Amount]
, vIB.EntryID
, vIB.[Type]
, matter.MatterID
FROM [37_All_InvoiceBreakdown] AS vIB
LEFT OUTER JOIN [02_Matter] AS matter ON vIB.[Matter-Key] = matter.MatterID

WHERE [Type] LIKE '%writeoff%'
--OR (vIB.Amount<0 AND [Type] IN ('Time', 'Expense'))


GO


IF object_ID(N'[dbo].[39_All_Invoice_Payment_Allocation]') IS NOT NULL 
           DROP VIEW [dbo].[39_All_Invoice_Payment_Allocation]
GO

CREATE   VIEW [dbo].[39_All_Invoice_Payment_Allocation]
AS
WITH CTE_GBcptA AS
(
SELECT (CASE WHEN GBRcptA.GBankARRcptAllocPRID >= 263 THEN 'Fee' WHEN GBRcptA.GBankARRcptAllocPRID BETWEEN 1 AND 6 THEN 'Disb' END) AS [Type]
, * 
FROM GBRcptA
WHERE ((GBRcptA.GBankARRcptAllocPRID BETWEEN 1 AND 6) OR GBRcptA.GBankARRcptAllocPRID >= 263)
)

SELECT DISTINCT GBRcptA.[Type] AS [Type]
, MAX(GBRcptA.GBankARRcptAllocDate) AS [Date]
, MAX(ClntInf.ClientInfoClientID) AS [Client_Number]
, MAX(LTRIM(RTRIM(ClntInf.ClientInfoDisplayAs))) AS [Name] -- ClientName
, LTRIM(RTRIM(GBComm.GBankCommInfCheck)) AS [Payment_Number]
, GBRcptA.GBankARRcptAllocCheckID AS [Entry_Number]
, LTRIM(RTRIM(CASE WHEN CHARINDEX('  ', dbo.MattInf.MatterInfoMatterNum) - 1>0 THEN LTRIM(RTRIM(LEFT(dbo.MattInf.MatterInfoMatterNum,CHARINDEX('  ', dbo.MattInf.MatterInfoMatterNum) - 1))) ELSE LTRIM(RTRIM(dbo.MattInf.MatterInfoMatterNum)) END)) AS [Matter_Number]
, LTRIM(RTRIM(Mattinf.MatterInfoFileDesc)) AS [Description] -- Matter Description
--, MAX((CASE WHEN CHARINDEX('  ', dbo.MattInf.MatterInfoMatterNum) - 1>0 THEN LTRIM(RTRIM(LEFT(dbo.MattInf.MatterInfoMatterNum,CHARINDEX('  ', dbo.MattInf.MatterInfoMatterNum) - 1))) ELSE LTRIM(RTRIM(dbo.MattInf.MatterInfoMatterNum)) END)) AS [Matter_Number]
--, MAX(Mattinf.MatterInfoFileDesc) AS [Description] -- Matter Description
, ARInv.ARInvoiceInvNumber AS [Invoice_Number]
,ARInv.InvoiceID
, LTRIM(RTRIM(ISNULL(dbo.LawInf.LawInfNickName,Disb_Coll_Lawyer.LawInfNickName))) AS LawyerNickName
, CONVERT(DECIMAL(18,2),SUM(CASE WHEN ((GBRcptA.GBankARRcptAllocPRID BETWEEN 5 AND 6) OR GBRcptA.GBankARRcptAllocPRID >= 263) THEN GBRcptA.GBankARRcptAllocAmount ELSE 0 END)) AS [Amount]
, CONVERT(DECIMAL(18,2),SUM(CASE WHEN GBRcptA.GBankARRcptAllocPRID BETWEEN 1 AND 2 THEN GBRcptA.GBankARRcptAllocAmount ELSE 0 END)) AS [Tax]
, CONVERT(DECIMAL(18,2),SUM(CASE WHEN GBRcptA.GBankARRcptAllocPRID BETWEEN 3 AND 4 THEN GBRcptA.GBankARRcptAllocAmount ELSE 0 END)) AS [Sales_Tax]
, IBA.Batch_Number
FROM CTE_GBcptA AS GBRcptA 
INNER JOIN ARInv ON GBRcptA.GBankARRcptAllocInvID = ARInv.InvoiceID AND ARInv.ARInvoiceStatus=0 AND GBRcptA.GBankARRcptAllocStatus=0 --AND GBRcptA.GBankARRcptAllocEntryType=0
LEFT OUTER JOIN GBComm ON CONVERT(NVARCHAR(200),GBRcptA.GBankARRcptAllocCheckID) = CONVERT(NVARCHAR(200),GBComm.GBankCommInfID) --AND GBankCommInfARAllocFlg=0
LEFT OUTER JOIN MattInf ON MattInf.MatterID = ARInv.MatterID
LEFT OUTER JOIN ClntInf ON ClntInf.ClientInfoClientID = MattInf.ClientInfoClientID
LEFT OUTER JOIN  dbo.PKINT ON GBRcptA.GBankARRcptAllocPRID = dbo.PKINT.A 
LEFT OUTER JOIN dbo.LawInf ON dbo.LawInf.LawyerID = dbo.PKINT.B
LEFT OUTER JOIN dbo.LawInf AS Disb_Coll_Lawyer ON Disb_Coll_Lawyer.LawyerID = ARInv.ARInvoiceCollLwyrID
LEFT OUTER JOIN Zzzz_vView_Invoice_Batch_Assigned AS IBA ON IBA.Invoice_ID = ARInv.InvoiceID

--WHERE ((GBRcptA.GBankARRcptAllocPRID BETWEEN 1 AND 6) OR GBRcptA.GBankARRcptAllocPRID >= 263)

GROUP BY GBRcptA.[Type]
, GBComm.GBankCommInfCheck 
, GBRcptA.GBankARRcptAllocCheckID 
, dbo.MattInf.MatterInfoMatterNum
, Mattinf.MatterInfoFileDesc
, ARInv.InvoiceID
, ARInv.ARInvoiceInvNumber 
, dbo.LawInf.LawInfNickName
, Disb_Coll_Lawyer.LawInfNickName
, IBA.Batch_Number


GO


IF object_ID(N'[dbo].[40_FDRC_All_InvoiceBreakdown]') IS NOT NULL 
           DROP VIEW [dbo].[40_FDRC_All_InvoiceBreakdown]
GO

CREATE   VIEW [dbo].[40_FDRC_All_InvoiceBreakdown]
AS  
    
    --WITH CTE_Tax_WO_Invs AS   
    --(  
    --    SELECT TimeEnt.EntryID  
    --    FROM TimeEnt  
    --    INNER JOIN TranIDX ON dbo.TimeEnt.EntryID = TranIDX.TranIndexSequenceID  
    --    INNER JOIN ARInv ON TimeEnt.TimeEntryInvID = ARInv.InvoiceID  
    --    LEFT OUTER JOIN (SELECT DISTINCT TimeEnt.TimeEntryInvID FROM TimeEnt INNER JOIN TranIDX ON dbo.TimeEnt.EntryID = TranIDX.TranIndexSequenceID  
    --    WHERE CONVERT(DECIMAL(18,2),TimeEntryAmount)<CONVERT(DECIMAL(18,2),0)  
    --    AND TranIDX.TranIndexStatus = 0  
    --    AND TimeEnt.TimeEntryInvID<>0  
    --    AND TranIDX.TranIndexEntryType IN (1,2,3,200,300,301,400,302,401,998,999)  
    --) AS Tbl_Neg ON Tbl_Neg.TimeEntryInvID = TimeEnt.TimeEntryInvID  
    --    WHERE 0=0  
    --    AND TranIDX.TranIndexStatus = 0  
    --    AND TranIDX.TranIndexEntryType IN (801,803)  
    --    AND TimeEnt.TimeEntryDate>=ARInv.ARInvoiceDate  
    --    AND Tbl_Neg.TimeEntryInvID IS NULL  
    --)   
    --,CTE_Tax_WO_Invs_4SLI AS   
    --( 
    --    SELECT TimeEnt.EntryID  
    --    FROM TimeEnt  
    --    INNER JOIN TranIDX ON dbo.TimeEnt.EntryID = TranIDX.TranIndexSequenceID  
    --    INNER JOIN ARInv ON TimeEnt.TimeEntryInvID = ARInv.InvoiceID  
    --    LEFT OUTER JOIN (SELECT DISTINCT TimeEnt.TimeEntryInvID 
    --                        FROM TimeEnt INNER JOIN TranIDX ON dbo.TimeEnt.EntryID = TranIDX.TranIndexSequenceID  
    --                        WHERE CONVERT(DECIMAL(18,2),TimeEntryAmount)<CONVERT(DECIMAL(18,2),0)  
    --                        AND TranIDX.TranIndexStatus = 0  
    --                        AND TimeEnt.TimeEntryInvID<>0  
    --                        AND TranIDX.TranIndexEntryType IN (1,2,3,200,300,301,400,302,401,998,999)  
    --                    ) AS Tbl_Neg ON Tbl_Neg.TimeEntryInvID = TimeEnt.TimeEntryInvID  
    --    WHERE 0=0  
    --    AND TranIDX.TranIndexStatus = 0  
    --    AND TranIDX.TranIndexEntryType IN (801,803)  
    --    AND TimeEnt.TimeEntryDate>=ARInv.ARInvoiceDate  
    --    AND Tbl_Neg.TimeEntryInvID IS NULL  
    --)   
WITH CTE_SingleLine_Item_Count AS  
    (  
    SELECT 'T' AS EntryType, TimeEnt.TimeEntryInvID AS InvoiceID, COUNT(TimeEnt.EntryID) AS Total_Records, SUM(CASE WHEN TranIDX.TranIndexEntryType IN (301,400,302,401) THEN 1 ELSE 0 END) AS Tax_Records  
    FROM TimeEnt  
    INNER JOIN TranIDX ON dbo.TimeEnt.EntryID = TranIDX.TranIndexSequenceID  
    WHERE 0=0  
    AND dbo.TranIDX.TranIndexStatus = 0  
    AND TimeEnt.TimeEntryInvID<>0  
    AND TranIDX.TranIndexEntryType IN (1,2,3,200,300,301,400,302,401,998,999,801,803)  
    --AND TimeEnt.EntryID NOT IN (SELECT EntryID FROM CTE_Tax_WO_Invs_4SLI)  
    GROUP BY TimeEnt.TimeEntryInvID  
  
    UNION ALL  
  
    SELECT 'E' AS EntryType, GBAlloc.GBankAllocInfInvID AS InvoiceID, COUNT(GBAlloc.GBankAllocInfAllocID) AS Total_Records, SUM(CASE WHEN GBankAllocInfEntryType IN (1700,1701,1803,1801,1802) THEN 1 ELSE 0 END) AS Tax_Records  
    FROM GBAlloc  
    WHERE 0=0  
    AND GBankAllocInfStatus=0  
    AND GBankAllocInfInvNumber<>0  
    AND GBankAllocInfEntryType IN (1400,1600,1650,6500,2000,2001,2002,1700,1701,1898,1899,1803,1801,1802)  
    GROUP BY GBAlloc.GBankAllocInfInvID  
    )  
, CTE_SingleLine_Item_Invoices AS  
    (  
        SELECT *   
        FROM CTE_SingleLine_Item_Count  
        WHERE Total_Records=Tax_Records  
    )  
, CTE_AfterCutoff_WO_Entries AS
    (
        SELECT DISTINCT TimeEnt.EntryID --, 'T' AS EntryType
        FROM TimeEnt  
        INNER JOIN TranIDX ON dbo.TimeEnt.EntryID = TranIDX.TranIndexSequenceID  
        INNER JOIN MattInf ON TimeEnt.MatterID = MattInf.MatterID  
        INNER JOIN ARInv ON TimeEnt.TimeEntryInvID = ARInv.InvoiceID  
  
        WHERE 0=0  
        AND dbo.TranIDX.TranIndexStatus = 0  
        AND TimeEnt.TimeEntryInvID<>0 
        AND TranIDX.TranIndexEntryType IN (801,803,998,999)
        AND TimeEnt.TimeEntryDate>CONCAT(YEAR(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1)), RIGHT(CONCAT('00',MONTH(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1))),2), RIGHT(CONCAT('00',DAY(DATEADD(MONTH, DATEDIFF(MONTH, -1, GETDATE())-1, -1))),2))
    )
  
SELECT TimeEnt.MatterID AS [Matter-Key]
, LTRIM(RTRIM(MattInf.MatterInfoMatterNum)) AS [Matter File#]  
, ISNULL(ARInv.ARInvoiceDate,TimeEnt.TimeEntryInvDate) AS [Invoice Date]  
, LTRIM(RTRIM(TimeEnt.TimeEntryInvNumber)) AS [Invoice#]  
, TimeEnt.TimeEntryInvID AS [Invoice Identifier]  
, '' AS [Client Name]  
, '' AS [Matter Name]  
, '' AS [Matter Status]  
, LTRIM(RTRIM(LawInf.LawInfLawyerName)) AS [Time Keeper]  
, (CASE WHEN TranIDX.TranIndexEntryType IN (1,2,3,200,300) OR ISNULL(SLI_Invs.InvoiceID,0)>0 THEN 'Time'   
    WHEN TranIDX.TranIndexEntryType IN (301,400) THEN 'Time GST'  
    WHEN TranIDX.TranIndexEntryType IN (302,401) THEN 'Time STax'  
    WHEN TranIDX.TranIndexEntryType IN (998,999) THEN 'Time Writeoff'  
    WHEN TranIDX.TranIndexEntryType=803 THEN 'Time GST Writeoff'  
    WHEN TranIDX.TranIndexEntryType=801 THEN 'Time STax Writeoff'  
END) AS [Entry Type]  
, TimeEnt.EntryID AS [Transaction Identifier]  
, '' AS [Rate-Type]  
, TimeEnt.TimeEntryDate AS [Entry Date]  
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesNickname)), N'') AS [ActivityCode]  
, ISNULL(LTRIM(RTRIM(dbo.TaskList.TaskListNickName)), N'') AS [Task Code/Expense Code]  
, '' AS [Task Name/Expense Name]  
, LTRIM(RTRIM(CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(TimeEnt.TimeEntryExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),TimeEnt.TimeEntryExplanation)) ELSE ISNULL(TimeEnt.TimeEntryExplanation, ActCode.ActivityCodesName) END)) AS [Description]  
, '' AS [Notes]  
, CONVERT(DECIMAL(18, 2),CASE WHEN --(TaskList.TaskListCategory = 1) AND --commented to get the Hours/Quantity values
            (LEN(TimeEnt.TimeEntryActualHours) <> 10) THEN CAST(TimeEnt.TimeEntryActualHours / 3600.0 AS decimal(18, 6)) ELSE 0 END) AS [Hours/Quantity]  
, CONVERT(DECIMAL(18, 2),TimeEnt.TimeEntryActualRate) AS [Rate/Price]  
, '' AS [Billing-Type]  
, (CASE WHEN TranIDX.TranIndexEntryType IN (1,2,3,200,300,998,999) OR ISNULL(SLI_Invs.InvoiceID,0)>0 THEN CONVERT(DECIMAL(18,2),TimeEnt.TimeEntryAmount) ELSE 0 END) AS [Fees Owed]
, 0 AS [Cost Owed]
, 0 AS [Finance Charge]
, (CASE WHEN TranIDX.TranIndexEntryType IN (301,400,803) THEN CONVERT(DECIMAL(18,2),TimeEnt.TimeEntryAmount) ELSE 0 END) AS [Fee Tax1]
, 0 AS [Cost Tax1]
, (CASE WHEN TranIDX.TranIndexEntryType IN (302,401,801) THEN CONVERT(DECIMAL(18,2),TimeEnt.TimeEntryAmount) ELSE 0 END) AS [Fee Tax2]
, 0 AS [Cost Tax2]
, CONVERT(DECIMAL(18,2),TimeEnt.TimeEntryAmount) AS [AR Balance]  
, '' AS [Comment for Analyst]  
, '' AS [Hard/Soft]  
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesName)), N'') AS [ActivityCodesName]  
, ISNULL(LTRIM(RTRIM(dbo.TaskList.TaskListName)), N'') AS [TaskListName]  
, CONVERT(NVARCHAR(500),'') AS [Type_Of_TransactionLevy]  
, ARInv.ARInvoiceInvNumber AS [Original Invoice#]
, IBA.Batch_Number  
  
FROM TimeEnt  
INNER JOIN TranIDX ON dbo.TimeEnt.EntryID = TranIDX.TranIndexSequenceID  
INNER JOIN MattInf ON TimeEnt.MatterID = MattInf.MatterID  
INNER JOIN ARInv ON TimeEnt.TimeEntryInvID = ARInv.InvoiceID  
LEFT OUTER JOIN LawInf ON LawInf.LawyerID = TimeEnt.LawyerID  
LEFT OUTER JOIN ActCode ON TimeEnt.TimeEntryActivity = ActCode.ActivityCodesID  
LEFT OUTER JOIN TaskList ON TimeEnt.AreaOfLawID = TaskList.TaskListID AND TaskList.TaskListCategory=1 AND TaskListNickName<>'BW'
INNER JOIN Zzzz_vView_Invoice_Batch_Assigned AS IBA ON IBA.Invoice_ID = ARInv.InvoiceID  
LEFT OUTER JOIN CTE_SingleLine_Item_Invoices AS SLI_Invs ON SLI_Invs.InvoiceID = TimeEnt.TimeEntryInvID AND SLI_Invs.EntryType='T'  
  
WHERE 0=0  
AND dbo.TranIDX.TranIndexStatus = 0  
AND TimeEnt.TimeEntryInvID<>0  
AND TranIDX.TranIndexEntryType IN (1,2,3,200,300,301,400,302,401,998,999,801,803)  
--AND TimeEnt.EntryID NOT IN (SELECT EntryID FROM CTE_Tax_WO_Invs)
AND TimeEnt.EntryID NOT IN (SELECT EntryID FROM CTE_AfterCutoff_WO_Entries)
  
UNION ALL  
  
SELECT GBAlloc.MatterID AS [Matter-Key]
, LTRIM(RTRIM(MattInf.MatterInfoMatterNum)) AS [Matter File#]  
, ISNULL(ARInv.ARInvoiceDate,GBAlloc.GBankAllocInfInvDate) AS [Invoice Date]  
, LTRIM(RTRIM(GBAlloc.GBankAllocInfInvNumber)) AS [Invoice#]  
, GBAlloc.GBankAllocInfInvID AS [Invoice Identifier]  
, '' AS [Client Name]  
, '' AS [Matter Name]  
, '' AS [Matter Status]  
, '' AS [Time Keeper]  
, (CASE WHEN GBankAllocInfEntryType IN (1400,1600,1650,6500,2000,2001) OR ISNULL(SLI_Invs.InvoiceID,0)>0 THEN 'Expense' --- 2000,2001 are For Transaction Levy Records  
    WHEN GBankAllocInfEntryType=1700 THEN 'Expense GST'   
    WHEN GBankAllocInfEntryType=1701 THEN 'Expense STax'   
    WHEN GBankAllocInfEntryType IN (1898,1899) THEN 'Expense Writeoff'  
    WHEN GBankAllocInfEntryType=1803 THEN 'Expense GST Writeoff'   
    WHEN GBankAllocInfEntryType IN (1801,1802) THEN 'Expense STax Writeoff'   
    WHEN GBankAllocInfEntryType=2002 THEN 'Expense Admin Fee' END  
  ) AS [Entry Type]  
, GBAlloc.GBankAllocInfAllocID AS [Transaction Identifier]  
, '' AS [Rate-Type]  
, TranIDX.TranIndexDate AS [Entry Date]  
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesNickname)), N'') AS [ActivityCode]  
, '' AS [Task Code/Expense Code]  
, '' AS [Task Name/Expense Name]  
, LTRIM(RTRIM(CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(GBAlloc.GBankAllocInfExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),GBAlloc.GBankAllocInfExplanation)) ELSE ISNULL(GBAlloc.GBankAllocInfExplanation, ActCode.ActivityCodesName) END)) AS [Description]  
, '' AS [Notes]  
, CONVERT(DECIMAL(18,2),CASE WHEN (GBAlloc.GBankAllocInfQuantity = 0) THEN 1 ELSE GBAlloc.GBankAllocInfQuantity END) AS [Hours/Quantity]  
, CONVERT(DECIMAL(18,2),CASE WHEN (GBAlloc.GBankAllocInfRate = 0) THEN GBAlloc.GBankAllocInfAmount ELSE GBAlloc.GBankAllocInfRate END) AS [Rate/Price]  
, '' AS [Billing-Type]  
, 0 AS [Fees Owed]
, (CASE WHEN GBankAllocInfEntryType IN (1400,1600,1650,6500,2000,2001,1898,1899) OR ISNULL(SLI_Invs.InvoiceID,0)>0 THEN CONVERT(DECIMAL(18,2),GBAlloc.GBankAllocInfAmount) ELSE 0 END) AS [Cost Owed]
, 0 AS [Finance Charge]
, 0 AS [Fee Tax1]
, (CASE WHEN ISNULL(SLI_Invs.InvoiceID,0)>0 THEN 0 ELSE (CASE WHEN GBankAllocInfEntryType IN (1700,1803)  THEN CONVERT(DECIMAL(18,2),GBAlloc.GBankAllocInfAmount) ELSE 0 END) END) AS [Cost Tax1]
, 0 AS [Fee Tax2]
, (CASE WHEN ISNULL(SLI_Invs.InvoiceID,0)>0 THEN 0 ELSE (CASE WHEN GBankAllocInfEntryType IN (1701,1801,1802) THEN CONVERT(DECIMAL(18,2),GBAlloc.GBankAllocInfAmount) ELSE 0 END) END) AS [Cost Tax2]
, CONVERT(DECIMAL(18,2),GBAlloc.GBankAllocInfAmount) AS [AR Balance]  
, '' AS [Comment for Analyst]  
, CASE WHEN (GBankAllocInfEntryType = 1600) THEN 'Soft' ELSE 'Hard' END AS [Hard/Soft]  
, ISNULL(LTRIM(RTRIM(dbo.ActCode.ActivityCodesName)), N'') AS [ActivityCodesName]  
, '' AS [TaskListName]  
, CONVERT(NVARCHAR(500),ISNULL((CASE WHEN GBankAllocInfEntryType=2000 THEN 'Real Estate' WHEN GBankAllocInfEntryType=2001 THEN 'Civil Litigation' END),'')) AS [Type_Of_TransactionLevy]  
, ARInv.ARInvoiceInvNumber AS [Original Invoice#]
, IBA.Batch_Number  
  
FROM GBAlloc  
INNER JOIN dbo.TranIDX ON dbo.TranIDX.TranIndexSequenceID = dbo.GBAlloc.GBankAllocInfAllocID  
INNER JOIN MattInf ON GBAlloc.MatterID = MattInf.MatterID  
INNER JOIN ARInv ON GBAlloc.GBankAllocInfInvID = ARInv.InvoiceID  
LEFT OUTER JOIN ActCode ON GBAlloc.GBankAllocInfActivityID = ActCode.ActivityCodesID  
INNER JOIN Zzzz_vView_Invoice_Batch_Assigned AS IBA ON IBA.Invoice_ID = ARInv.InvoiceID  
LEFT OUTER JOIN CTE_SingleLine_Item_Invoices AS SLI_Invs ON SLI_Invs.InvoiceID = GBAlloc.GBankAllocInfInvID AND SLI_Invs.EntryType='E'  
  
WHERE 0=0  
AND GBankAllocInfStatus=0  
AND GBankAllocInfInvNumber<>0  
--AND GBankAllocInfEntryType IN (1400,1600,1650,6500,2000,2001,2002,1700,1701,1898,1899,1803,1801,1802)
AND GBankAllocInfEntryType IN (1400,1600,1650,6500,2000,2001,2002,1700,1701)  


GO


IF object_ID(N'[dbo].[41_FDRC_All_Invoices_WriteOff]') IS NOT NULL 
           DROP VIEW [dbo].[41_FDRC_All_Invoices_WriteOff]
GO

CREATE   VIEW [dbo].[41_FDRC_All_Invoices_WriteOff]
AS

--WITH CTE_Tax_WO_Invs AS 
--(
--SELECT TimeEnt.EntryID
--FROM TimeEnt
--INNER JOIN TranIDX ON dbo.TimeEnt.EntryID = TranIDX.TranIndexSequenceID
--INNER JOIN ARInv ON TimeEnt.TimeEntryInvID = ARInv.InvoiceID
--LEFT OUTER JOIN (SELECT DISTINCT TimeEnt.TimeEntryInvID FROM TimeEnt INNER JOIN TranIDX ON dbo.TimeEnt.EntryID = TranIDX.TranIndexSequenceID
--WHERE CONVERT(DECIMAL(18,2),TimeEntryAmount)<CONVERT(DECIMAL(18,2),0)
--AND TranIDX.TranIndexStatus = 0
--AND TimeEnt.TimeEntryInvID<>0
--AND TranIDX.TranIndexEntryType IN (1,2,3,200,300,301,400,302,401,998,999)
--) AS Tbl_Neg ON Tbl_Neg.TimeEntryInvID = TimeEnt.TimeEntryInvID
--WHERE 0=0
--AND TranIDX.TranIndexStatus = 0
--AND TranIDX.TranIndexEntryType IN (801,803)
--AND TimeEnt.TimeEntryDate>=ARInv.ARInvoiceDate
--AND Tbl_Neg.TimeEntryInvID IS NULL
--) 

SELECT LTRIM(RTRIM(vIB.MatterFile#)) AS [Matter-Key]
, vIB.Invoice# AS [Invoice Number]
, vIB.InvoiceDate AS [Invoice Date]
, LTRIM(RTRIM((CASE WHEN ISNULL(matter.[Contact Last Name],'')<>'' THEN matter.[Contact Last Name] + ', ' ELSE '' END) + matter.[Contact First Name])) AS [Client Name]
, LTRIM(RTRIM(matter.[Matter Name])) AS [Matter Name]
, (CASE WHEN vIB.[Type] IN ('Time', 'Time Writeoff') THEN 'Fee' 
		WHEN vIB.[Type] IN ('Time GST Writeoff') THEN 'Tax1OnFee'
		WHEN vIB.[Type] IN ('Time STax Writeoff') THEN 'Tax2OnFee'
		WHEN vIB.[Type] IN ('Expense', 'Expense Writeoff') THEN 'InhouseReimbursedExpense_4250' 
		WHEN vIB.[Type] IN ('Expense GST Writeoff') THEN 'Tax1OnSoftCost'
		WHEN vIB.[Type] IN ('Expense STax Writeoff') THEN 'Tax2OnSoftCost'
		ELSE vIB.[Type] END) AS [Chart Of Account]
, vIB.EntryDate AS [Change Date]
, LTRIM(RTRIM(vIB.Description)) AS Note
, vIB.Amount AS [Change Amount]
,vIB.InvoiceID
, vIB.EntryID
, vIB.[Type]
, IBA.Batch_Number

FROM [37_All_InvoiceBreakdown] AS vIB
LEFT OUTER JOIN [02_Matter] AS matter ON vIB.[Matter-Key] = matter.MatterID
INNER JOIN Zzzz_vView_Invoice_Batch_Assigned AS IBA ON IBA.Invoice_ID = vIB.InvoiceID

WHERE [Type] IN ('Expense Writeoff','Expense GST Writeoff','Expense STax Writeoff')
--OR vIB.EntryID IN (SELECT EntryID FROM CTE_Tax_WO_Invs)

GO


IF object_ID(N'[dbo].[42_FDRC_All_Payment_Allocation]') IS NOT NULL 
           DROP VIEW [dbo].[42_FDRC_All_Payment_Allocation]
GO

CREATE   VIEW [dbo].[42_FDRC_All_Payment_Allocation]
AS
WITH CTE_GBcptA AS
(
SELECT (CASE WHEN GBRcptA.GBankARRcptAllocPRID >= 263 THEN 'Fee' WHEN GBRcptA.GBankARRcptAllocPRID BETWEEN 1 AND 6 THEN 'Disb' END) AS [Type]
, * 
FROM GBRcptA
WHERE ((GBRcptA.GBankARRcptAllocPRID BETWEEN 1 AND 6) OR GBRcptA.GBankARRcptAllocPRID >= 263)
)

SELECT DISTINCT GBRcptA.[Type] AS [Type]
, MAX(GBRcptA.GBankARRcptAllocDate) AS [Date]
, MAX(ClntInf.ClientInfoClientID) AS [Client_Number]
, MAX(LTRIM(RTRIM(ClntInf.ClientInfoDisplayAs))) AS [Name] -- ClientName
, LTRIM(RTRIM(GBComm.GBankCommInfCheck)) AS [Payment_Number]
, GBRcptA.GBankARRcptAllocCheckID AS [Entry_Number]
, LTRIM(RTRIM(CASE WHEN CHARINDEX('  ', dbo.MattInf.MatterInfoMatterNum) - 1>0 THEN LTRIM(RTRIM(LEFT(dbo.MattInf.MatterInfoMatterNum,CHARINDEX('  ', dbo.MattInf.MatterInfoMatterNum) - 1))) ELSE LTRIM(RTRIM(dbo.MattInf.MatterInfoMatterNum)) END)) AS [Matter_Number]
, LTRIM(RTRIM(Mattinf.MatterInfoFileDesc)) AS [Description] -- Matter Description
--, MAX((CASE WHEN CHARINDEX('  ', dbo.MattInf.MatterInfoMatterNum) - 1>0 THEN LTRIM(RTRIM(LEFT(dbo.MattInf.MatterInfoMatterNum,CHARINDEX('  ', dbo.MattInf.MatterInfoMatterNum) - 1))) ELSE LTRIM(RTRIM(dbo.MattInf.MatterInfoMatterNum)) END)) AS [Matter_Number]
--, MAX(Mattinf.MatterInfoFileDesc) AS [Description] -- Matter Description
, ARInv.ARInvoiceInvNumber AS [Invoice_Number]
,ARInv.InvoiceID
, LTRIM(RTRIM(ISNULL(dbo.LawInf.LawInfNickName,Disb_Coll_Lawyer.LawInfNickName))) AS LawyerNickName
, CONVERT(DECIMAL(18,2),SUM(CASE WHEN ((GBRcptA.GBankARRcptAllocPRID BETWEEN 5 AND 6) OR GBRcptA.GBankARRcptAllocPRID >= 263) THEN GBRcptA.GBankARRcptAllocAmount ELSE 0 END)) AS [Amount]
, CONVERT(DECIMAL(18,2),SUM(CASE WHEN GBRcptA.GBankARRcptAllocPRID BETWEEN 1 AND 2 THEN GBRcptA.GBankARRcptAllocAmount ELSE 0 END)) AS [Tax]
, CONVERT(DECIMAL(18,2),SUM(CASE WHEN GBRcptA.GBankARRcptAllocPRID BETWEEN 3 AND 4 THEN GBRcptA.GBankARRcptAllocAmount ELSE 0 END)) AS [Sales_Tax]
, IBA.Batch_Number
FROM CTE_GBcptA AS GBRcptA 
INNER JOIN ARInv ON GBRcptA.GBankARRcptAllocInvID = ARInv.InvoiceID AND ARInv.ARInvoiceStatus=0 AND GBRcptA.GBankARRcptAllocStatus=0 --AND GBRcptA.GBankARRcptAllocEntryType=0
LEFT OUTER JOIN GBComm ON CONVERT(NVARCHAR(200),GBRcptA.GBankARRcptAllocCheckID) = CONVERT(NVARCHAR(200),GBComm.GBankCommInfID) --AND GBankCommInfARAllocFlg=0
LEFT OUTER JOIN MattInf ON MattInf.MatterID = ARInv.MatterID
LEFT OUTER JOIN ClntInf ON ClntInf.ClientInfoClientID = MattInf.ClientInfoClientID
LEFT OUTER JOIN  dbo.PKINT ON GBRcptA.GBankARRcptAllocPRID = dbo.PKINT.A 
LEFT OUTER JOIN dbo.LawInf ON dbo.LawInf.LawyerID = dbo.PKINT.B
LEFT OUTER JOIN dbo.LawInf AS Disb_Coll_Lawyer ON Disb_Coll_Lawyer.LawyerID = ARInv.ARInvoiceCollLwyrID
INNER JOIN Zzzz_vView_Invoice_Batch_Assigned AS IBA ON IBA.Invoice_ID = ARInv.InvoiceID

--WHERE ((GBRcptA.GBankARRcptAllocPRID BETWEEN 1 AND 6) OR GBRcptA.GBankARRcptAllocPRID >= 263)

GROUP BY GBRcptA.[Type]
, GBComm.GBankCommInfCheck 
, GBRcptA.GBankARRcptAllocCheckID 
, dbo.MattInf.MatterInfoMatterNum
, Mattinf.MatterInfoFileDesc
, ARInv.InvoiceID
, ARInv.ARInvoiceInvNumber 
, dbo.LawInf.LawInfNickName
, Disb_Coll_Lawyer.LawInfNickName
, IBA.Batch_Number


GO


IF object_ID(N'[dbo].[99_Provisional_Write_Off_Journals]') IS NOT NULL 
           DROP VIEW [dbo].[99_Provisional_Write_Off_Journals]
GO

CREATE   VIEW [dbo].[99_Provisional_Write_Off_Journals]
AS

SELECT MV.[Matter File #] AS [Matter File#]
, I.ARInvoiceInvNumber AS [Invoice Number]
, I.ARInvoiceDate AS [Invoice Date]
, C.[Display-Name] AS [Client Name]
, MV.[Matter Name]
, '' AS [Chart Of Account]
, LS.ARLawyerSplitDate AS [Change Date]
, WO.ARWriteOffExplanation AS Note
, LS.ARLawyerSplitAmount AS [Change Amount]

, I.InvoiceID
, WO.WOID AS [Entry#]
, I.MatterID AS Matter_Key
, GL.GLAcctID AS GLID
, LTRIM(RTRIM(GL.GLAccountNickName)) AS GL_NickName
, GL.GLAccountAcctName AS GL_Description
--, ARLawyerSplitGLID - 65536 AS Ori_GLID
, MV.[Matter-Key (Do not change)]
, MV.Client_No
, MV.[Contact-Key (Do not change)]

FROM ARInv AS I
INNER JOIN ARWO AS WO ON I.InvoiceID = WO.ARWriteOffInvID
INNER JOIN ARLwySpl AS LS ON LS.WOID = WO.WOID
--INNER JOIN GLAcct AS GL ON GL.GLAcctID = (LS.ARLawyerSplitGLID - 65536)
INNER JOIN GLAcct AS GL ON GL.GLAcctID = LS.ARLawyerSplitGLID
LEFT OUTER JOIN [02_Matter] AS MV ON MV.MatterID = I.MatterID
LEFT OUTER JOIN [01_Contact] AS C ON MV.[Contact-Key (Do not change)] = C.Identifier

WHERE 0=0
AND I.ARInvoiceStatus = 0
AND WO.ARWriteOffStatus = 0
AND LS.ARLawyerSplitStatus = 0


GO


IF object_ID(N'[dbo].[98_Split_Lawyer_Charges]') IS NOT NULL 
           DROP VIEW [dbo].[98_Split_Lawyer_Charges]
GO

CREATE   VIEW [98_Split_Lawyer_Charges]
AS
SELECT CL.CaseLawyerID
, CL.MatterID AS Matter_Key
, CL.LawyerID
, LTRIM(RTRIM(LI.LawInfNickName)) AS Lawyer_Nick_Name
, CL.TaskID
, LTRIM(RTRIM(CASE WHEN CL.LawyerID>0 THEN TL.TaskListName ELSE AC.ActivityCodesName END)) AS TaskName
, CL.CaseLawyerRateID
, CL.CaseLawyerRateAmt
, CL.CaseLawyerCasePct

, M.[Display-Name] AS Client_Name
, M.[Matter Name] AS Matter_Name
, M.[Matter File #]

FROM CaseLwyr AS CL
LEFT OUTER JOIN LawInf AS LI ON LI.LawyerID = CL.LawyerID
LEFT OUTER JOIN TaskList AS TL ON TL.TaskListID = CL.TaskID
LEFT OUTER JOIN ActCode AS AC ON AC.ActivityCodesID = CL.TaskID
LEFT OUTER JOIN [02_Matter] AS M ON CL.MatterID = M.[Matter-Key (Do not change)]

WHERE 0=0
AND CONVERT(DECIMAL(18,2),CL.CaseLawyerCasePct)<>CONVERT(DECIMAL(18,2),100)
--AND (CL.CaseLawyerRateAmt>0 OR CaseLawyerRateID>0)
--AND CL.MatterID=5076

GO


IF object_ID(N'[dbo].[stg_vw_PCLaw_Client]') IS NOT NULL 
           DROP VIEW [dbo].[stg_vw_PCLaw_Client]
GO



CREATE     VIEW [dbo].[stg_vw_PCLaw_Client] AS
SELECT
    -- 1. Standard Tabs3 Adapter Target Fields (Client Loader Requirements)
    SourceID,
    CAST(Client AS VARCHAR(12)) AS CLIENT_NUMBER,
    LEFT(MatterName, 50) AS CLIENT_NAME,
    LEFT(c_Address1, 40) AS TABS3_ADDRESS_1,
    LEFT(c_Address2, 40) AS TABS3_ADDRESS_2,
    LEFT(c_City, 20) AS TABS3_CITY,
    LEFT(c_State, 2) AS TABS3_STATE,
    LEFT(c_Zip, 10) AS TABS3_ZIP,
    LEFT(c_PhoneMain, 20) AS TABS3_PHONE,
    '' AS PRIMARY_ATTY,
    LEFT(c_DateOpened, 10) AS TABS3_DATE_OPENED,

    -- 2. EXACT 1:1 Juris Database Columns (00008_OH_Clients Schema)
    CAST('C' AS VARCHAR(1))                             AS [RecordType],
    CAST(NULL AS VARCHAR(6))                            AS [InfoType],
    CAST(NULL AS NVARCHAR(255))                         AS [Owner],
    CAST(NULL AS NVARCHAR(255))                         AS [WorkGroup],
    CAST(NULL AS VARCHAR(99))                           AS [OrigClient],
    CAST(Client AS VARCHAR(6))                          AS [ClientCode],
    CAST(LEFT(MatterName, 30) AS VARCHAR(30))           AS [FullName],
    CAST(NULL AS VARCHAR(1))                            AS [Title],
    CAST(NULL AS VARCHAR(1))                            AS [FirstName],
    CAST(NULL AS VARCHAR(1))                            AS [Middle],
    CAST(NULL AS VARCHAR(1))                            AS [LastName],
    CAST(NULL AS VARCHAR(1))                            AS [Suffix],
    CAST(NULL AS VARCHAR(1))                            AS [SortName],
    CAST(NULL AS VARCHAR(1))                            AS [JobTitle],
    CAST(LEFT(c_CliContactName, 30) AS VARCHAR(30))     AS [Attn],
    CAST(LEFT(c_Address1, 250) AS VARCHAR(250))         AS [Address1],
    CAST(LEFT(c_Address2, 1) AS VARCHAR(1))             AS [Address2],
    CAST(NULL AS VARCHAR(1))                            AS [Address3],
    CAST(LEFT(c_City, 20) AS VARCHAR(20))               AS [City],
    CAST(LEFT(c_Zip, 9) AS VARCHAR(9))                  AS [Zip],
    CAST(LEFT(c_Country, 20) AS VARCHAR(20))            AS [Country],
    CAST(LEFT(c_PhoneMain, 20) AS VARCHAR(20))          AS [PhoneMain],
    CAST(LEFT(c_PhoneFax, 20) AS VARCHAR(20))           AS [PhoneFax],
    CAST(LEFT(c_PhoneHome, 1) AS VARCHAR(1))            AS [PhoneHome],
    CAST(LEFT(c_PhoneMobile, 1) AS VARCHAR(1))          AS [PhoneMobile],
    CAST(c_DateOpened AS NVARCHAR(4000))                AS [DateOpened],
    CAST(LEFT(c_EMail, 255) AS VARCHAR(255))            AS [EMail],
    CAST(NULL AS VARCHAR(1))                            AS [WebSite],
    CAST(NULL AS NVARCHAR(4000))                        AS [OrigID],
    CAST(NULL AS NVARCHAR(4000))                        AS [OrigIDName],
    CAST(LEFT(c_RateCode, 4) AS VARCHAR(4))             AS [RateCode],
    CAST(NULL AS VARCHAR(1))                            AS [ChgInterest],
    CAST(NULL AS DECIMAL(18,2))                         AS [InterestRate],
    CAST(NULL AS NVARCHAR(255))                         AS [MinInterest],
    CAST(NULL AS SMALLINT)                              AS [GracePeriod],
    CAST(NULL AS NVARCHAR(255))                         AS [ClientBills],
    CAST(NULL AS NVARCHAR(255))                         AS [InvStyle],
    CAST(NULL AS NVARCHAR(255))                         AS [CoverStyle],
    CAST(NULL AS NVARCHAR(255))                         AS [RemStyle],
    CAST(NULL AS VARCHAR(30))                           AS [TaskSet],
    CAST(NULL AS NVARCHAR(255))                         AS [PrintInvoice],
    CAST(NULL AS VARCHAR(1))                            AS [EMailInvoice],
    CAST(NULL AS VARCHAR(1))                            AS [EMailFormat],
    CAST(NULL AS VARCHAR(1))                            AS [DiscountPercent],
    CAST(NULL AS NVARCHAR(255))                         AS [TimeIncrements],
    CAST(NULL AS VARCHAR(1))                            AS [EDIFormat],
    CAST(NULL AS VARCHAR(1))                            AS [Date1],
    CAST(NULL AS VARCHAR(1))                            AS [Date2],
    CAST(NULL AS VARCHAR(1))                            AS [Date3],
    CAST(NULL AS VARCHAR(1))                            AS [Date4],
    CAST(NULL AS VARCHAR(1))                            AS [ShortDesc1],
    CAST(NULL AS VARCHAR(1))                            AS [ShortDesc2],
    CAST(NULL AS VARCHAR(1))                            AS [ShortDesc3],
    CAST(NULL AS VARCHAR(1))                            AS [ShortDesc4],
    CAST(NULL AS VARCHAR(1))                            AS [LongDesc1],
    CAST(NULL AS VARCHAR(1))                            AS [LongDesc2],
    CAST(NULL AS VARCHAR(1))                            AS [LongDesc3],
    CAST(NULL AS VARCHAR(1))                            AS [LongDesc4],
    CAST(NULL AS VARCHAR(1))                            AS [Notes],
    CAST(LEFT(c_State, 2) AS VARCHAR(2))                AS [State],
    CAST(NULL AS NVARCHAR(255))                         AS [AdminFeePcnt],
    CAST(NULL AS VARCHAR(1))                            AS [EMailAddExistingContact],
    CAST(NULL AS NVARCHAR(255))                         AS [ValidateCost],
    CAST(NULL AS NVARCHAR(255))                         AS [Validate],
    CAST(NULL AS VARCHAR(1))                            AS [AdditionalNotes],
    CAST(NULL AS NVARCHAR(255))                         AS [SalesTaxCode],
    TRY_CAST(SourceID AS INT)                           AS [Identifier],
    CAST(LEFT(c_CliReportingName, 30) AS VARCHAR(30))   AS [CliReportingName],
    CAST(LEFT(MatterName, 30) AS VARCHAR(30))           AS [CliNickName],
    CAST(LEFT(c_CliContactName, 30) AS VARCHAR(30))     AS [CliContactName],
    CAST(LEFT(c_BilAdrName, 50) AS VARCHAR(50))         AS [BilAdrName],
    CAST(NULL AS VARCHAR(30))                           AS [CliSourceOfBusiness],
    CAST(NULL AS INT)                                   AS [CliPrimaryAddr],
    CAST(NULL AS VARCHAR(1))                            AS [Has_Primary_Address],
    CAST(NULL AS INT)                                   AS [CliType],
    CAST(NULL AS VARCHAR(1))                            AS [Is_Consolidated],
    CAST(NULL AS VARCHAR(30))                           AS [Consolidation],
    CAST(NULL AS VARCHAR(4))                            AS [Conso_BillLayout_Code],
    CAST(NULL AS VARCHAR(4))                            AS [Conso_PreBillLayout_Code],
    CAST(NULL AS VARCHAR(1))                            AS [Enable_Budgeting],
    CAST(NULL AS CHAR(1))                               AS [Require_PhaseNumber_On_All_Trans],
    CAST(NULL AS CHAR(1))                               AS [Require_TaskCodes_On_All_TimeEntries],
    CAST(NULL AS CHAR(1))                               AS [Require_ActCodes_On_All_TimeEntries],
    CAST(NULL AS CHAR(1))                               AS [Require_TaskCodes_On_All_ExpEntries],

    -- 3. Native Source Columns
    MatterKey,
    MatterName,
    Client,
    Matter,
    TABS3_CLIENT_ID,
    MatDescription,
    MatRemarks,
    c_CliReportingName,
    c_CliContactName,
    c_BilAdrName,
    c_Address1,
    c_Address2,
    c_City,
    c_State,
    c_Zip,
    c_Country,
    c_PhoneMain,
    c_PhoneFax,
    c_PhoneHome,
    c_PhoneMobile,
    c_EMail,
    c_DateOpened,
    c_RateCode
FROM [3818_PCLaw_FD].dbo.vw_Adapter_Client;

GO


IF object_ID(N'[dbo].[stg_vw_PCLaw_Category]') IS NOT NULL 
           DROP VIEW [dbo].[stg_vw_PCLaw_Category]
GO


-- ============================================================================
-- 1. STAGING VIEW: Category (Physical Table: Category)
-- ============================================================================
CREATE     VIEW [dbo].[stg_vw_PCLaw_Category] AS
SELECT 
    CategoryID                                           AS SourceID,
    CAST(CategoryID AS INT)                              AS CATEGORY_NUMBER,
    CAST(CategoryTitle AS VARCHAR(255))                  AS DESCRIPTION,
    CAST(CategoryNickName AS VARCHAR(20))                AS CODE_SET,
    CAST(NULL AS NVARCHAR(50))                           AS OldCode,
    CAST(NULL AS FLOAT)                                  AS Code,
    CAST(CategoryTitle AS NVARCHAR(255))                 AS [Desc],
    CAST(CategoryQuickBooksID AS VARCHAR(50))            AS Account,
    CAST(NULL AS FLOAT)                                  AS Dept,
    CAST(NULL AS BIGINT)                                 AS AreaOfLawID,
    CAST(NULL AS VARCHAR(255))                           AS AreaOfLawName,
    CAST(NULL AS VARCHAR(20))                            AS AreaOfLawNickName,
    CAST(NULL AS TINYINT)                                AS AreaOfLawStatus,
    CAST(NULL AS BIGINT)                                 AS AreaOfLawFlags,
    CAST(NULL AS VARCHAR(50))                            AS AreaOfLawQBID,
    CAST(NULL AS BIGINT)                                 AS BillSettingsID
FROM dbo.Category;

GO


IF object_ID(N'[dbo].[stg_vw_PCLaw_Relation]') IS NOT NULL 
           DROP VIEW [dbo].[stg_vw_PCLaw_Relation]
GO



CREATE       VIEW [dbo].[stg_vw_PCLaw_Relation] AS
SELECT
    -- 1. Standard Tabs3 Adapter Target Fields (Relation Loader Requirements)
    SourceID,
    CAST(LEFT(Client_ID, 12) AS VARCHAR(12))        AS CLIENT_NUMBER,
    ''                                              AS MATTER_NUMBER,
    CAST(LEFT(Contact, 50) AS VARCHAR(50))          AS CONTACT_NAME,
    CAST(LEFT(How_Related, 20) AS VARCHAR(20))      AS RELATIONSHIP_TYPE,

    -- 2. EXACT 1:1 Juris Database Columns (00013_OH_Conflicts_Client_Matter Schema)
    CAST(LEFT(How_Related, 12) AS VARCHAR(12))      AS [RelationShip],
    CAST(Contact AS VARCHAR(MAX))                   AS [Name],
    CAST(LEFT(Client_ID, 6) AS VARCHAR(6))          AS [Client],
    CAST('' AS VARCHAR(6))                          AS [Matter],
    CAST(NULL AS VARCHAR(100))                      AS [Employer],
    CAST(NULL AS VARCHAR(20))                       AS [TaxID],
    CAST(NULL AS VARCHAR(100))                      AS [DBA],
    CAST(LEFT(Notes, 30) AS VARCHAR(30))            AS [Notes],
    CAST(NULL AS VARCHAR(1))                        AS [RelationData],
    CAST(NULL AS VARCHAR(1))                        AS [RelationType],
    CAST(NULL AS VARCHAR(MAX))                      AS [MatDescription],
    CAST(NULL AS VARCHAR(250))                      AS [MatRemarks],
    TRY_CAST(SourceID AS INT)                       AS [MatterKey],
    CAST(LEFT(Client_ID, 6) AS VARCHAR(6))          AS [ClientCode],
    CAST('' AS VARCHAR(6))                          AS [MatterCode],
    CAST('' AS VARCHAR(MAX))                        AS [MatterName],
    CAST(NULL AS VARCHAR(1))                        AS [ShortName],
    CAST(NULL AS VARCHAR(2))                        AS [PracticeArea],
    CAST(NULL AS VARCHAR(1))                        AS [Jurisdiction],
    CAST(NULL AS NVARCHAR(255))                     AS [WorkGroup],
    CAST(NULL AS FLOAT)                             AS [Dept],
    CAST(NULL AS VARCHAR(1))                        AS [Location],
    CAST(NULL AS VARCHAR(1))                        AS [SalesTaxCode],
    CAST(NULL AS NVARCHAR(4000))                    AS [DateOpened],
    CAST(NULL AS NVARCHAR(4000))                    AS [Closed],
    CAST(NULL AS NVARCHAR(4000))                    AS [OrigID],
    CAST(NULL AS INT)                               AS [RespID],
    CAST(NULL AS INT)                               AS [MngID],
    CAST(NULL AS INT)                               AS [ProjectID],
    CAST(NULL AS VARCHAR(1))                        AS [PrimaryID],
    CAST(NULL AS VARCHAR(1))                        AS [AssignedID],
    CAST(NULL AS VARCHAR(1))                        AS [SecondaryID],
    CAST(NULL AS VARCHAR(1))                        AS [AssistantID],
    CAST(NULL AS VARCHAR(1))                        AS [FlagFees],
    CAST(NULL AS VARCHAR(1))                        AS [FlagExps],
    CAST(NULL AS SMALLINT)                          AS [BillCycle],
    CAST(NULL AS VARCHAR(1))                        AS [ValidateCost],
    CAST(NULL AS VARCHAR(4))                        AS [RateCode],
    CAST(NULL AS VARCHAR(1))                        AS [FixedRate],
    CAST(NULL AS MONEY)                             AS [FlatAmt],
    CAST(NULL AS VARCHAR(1))                        AS [ChgInterest],
    CAST(NULL AS INT)                               AS [InterestRate],
    CAST(NULL AS NVARCHAR(255))                     AS [MinInterest],
    CAST(NULL AS SMALLINT)                          AS [GracePeriod],
    CAST(NULL AS NVARCHAR(255))                     AS [InvStyle],
    CAST(NULL AS NVARCHAR(255))                     AS [CoverStyle],
    CAST(NULL AS NVARCHAR(255))                     AS [RemStyle],
    CAST(NULL AS VARCHAR(1))                        AS [TaskSet],
    CAST(NULL AS NVARCHAR(255))                     AS [PrintInvoice],
    CAST(NULL AS VARCHAR(1))                        AS [EMailInvoice],
    CAST(NULL AS VARCHAR(7))                        AS [EMailFormat],
    CAST(NULL AS VARCHAR(1))                        AS [EDIFormat],
    CAST(NULL AS VARCHAR(1))                        AS [CrossRef],
    CAST(NULL AS VARCHAR(1))                        AS [OppCounsel],
    CAST(NULL AS VARCHAR(1))                        AS [FileLoc],
    CAST(NULL AS VARCHAR(1))                        AS [RefBy],
    CAST(NULL AS VARCHAR(1))                        AS [FeeDescCharLimit],
    CAST(NULL AS VARCHAR(30))                       AS [MatterDesc],
    CAST(NULL AS VARCHAR(30))                       AS [MatterNotes],
    CAST(NULL AS VARCHAR(250))                      AS [BillingNotes],
    CAST(NULL AS NVARCHAR(255))                     AS [FeeArgmt],
    CAST(NULL AS DECIMAL(18,2))                     AS [DiscountPercent],
    CAST(NULL AS NVARCHAR(255))                     AS [TimeIncrements],
    CAST(NULL AS VARCHAR(1))                        AS [AdminFeePercent],
    CAST(NULL AS VARCHAR(1))                        AS [BudgetHours],
    CAST(NULL AS MONEY)                             AS [BudgetFees],
    CAST(NULL AS VARCHAR(1))                        AS [BudgetExpenses],
    CAST(NULL AS VARCHAR(1))                        AS [Date1],
    CAST(NULL AS VARCHAR(1))                        AS [Date2],
    CAST(NULL AS VARCHAR(1))                        AS [Date3],
    CAST(NULL AS VARCHAR(1))                        AS [Date4],
    CAST(NULL AS VARCHAR(1))                        AS [ShortDesc1],
    CAST(NULL AS VARCHAR(1))                        AS [ShortDesc2],
    CAST(NULL AS VARCHAR(1))                        AS [ShortDesc3],
    CAST(NULL AS VARCHAR(1))                        AS [ShortDesc4],
    CAST(NULL AS VARCHAR(1))                        AS [LongDesc1],
    CAST(NULL AS VARCHAR(1))                        AS [LongDesc2],
    CAST(NULL AS VARCHAR(1))                        AS [LongDesc3],
    CAST(NULL AS VARCHAR(1))                        AS [LongDesc4],
    CAST(NULL AS VARCHAR(1))                        AS [LongDesc5],
    CAST(NULL AS VARCHAR(1))                        AS [LongDesc6],
    CAST(NULL AS VARCHAR(1))                        AS [AdditionalNotes],
    CAST(NULL AS VARCHAR(1))                        AS [ParentClient],
    CAST(NULL AS VARCHAR(1))                        AS [DeferredFromBilling],
    CAST(NULL AS VARCHAR(1))                        AS [ValidateThreshold],
    CAST(NULL AS VARCHAR(1))                        AS [EmailName],
    CAST(NULL AS VARCHAR(1))                        AS [EMailAddExistingContact],
    TRY_CAST(SourceID AS INT)                       AS [Identifier],
    CAST(NULL AS INT)                               AS [ClientKey],
    CAST(NULL AS CHAR(1))                           AS [MatStatusFlag],
    CAST(NULL AS CHAR(1))                           AS [MatLockFlag],
    CAST(NULL AS NVARCHAR(4000))                    AS [MatDateClosed],
    CAST(NULL AS INT)                               AS [MatBillTo],
    CAST(NULL AS MONEY)                             AS [MatPPDBalance],
    CAST(NULL AS NVARCHAR(4000))                    AS [MatDateLastPaymt],
    CAST(NULL AS NVARCHAR(4000))                    AS [MatDateLastBill],
    CAST(NULL AS VARCHAR(30))                       AS [ClientName],
    CAST(NULL AS NVARCHAR(4000))                    AS [OrigIDName],
    CAST(NULL AS NVARCHAR(255))                     AS [RespIDName],
    CAST(NULL AS NVARCHAR(255))                     AS [MngIDName],
    CAST(NULL AS NVARCHAR(255))                     AS [ProjectIDName],
    CAST(NULL AS VARCHAR(1))                        AS [Enable_Budgeting],
    CAST(NULL AS SMALLINT)                          AS [Budget_Phase],
    CAST(NULL AS CHAR(1))                           AS [Require_PhaseNumber_On_All_Trans],
    CAST(NULL AS CHAR(1))                           AS [Require_TaskCodes_On_All_TimeEntries],
    CAST(NULL AS CHAR(1))                           AS [Require_ActCodes_On_All_TimeEntries],
    CAST(NULL AS CHAR(1))                           AS [Require_TaskCodes_On_All_ExpEntries],
    CAST(NULL AS VARCHAR(4))                        AS [BillLayoutCode],
    CAST(NULL AS VARCHAR(255))                      AS [BillLayoutDescription],
    CAST(NULL AS NVARCHAR(255))                     AS [OrionBillLayoutDescription],
    CAST(NULL AS VARCHAR(4))                        AS [PreBillLayoutCode],
    CAST(NULL AS VARCHAR(255))                      AS [PreBillLayoutDescription],
    CAST(NULL AS NVARCHAR(255))                     AS [OrionPreBillLayoutDescription],
    CAST(NULL AS VARCHAR(1))                        AS [Is_Consolidated],
    CAST(NULL AS INT)                               AS [Is_Closed_Matter],
    CAST(NULL AS VARCHAR(4))                        AS [Ori_RateSet],
    CAST(NULL AS INT)                               AS [BilAdrName],
    CAST(NULL AS VARCHAR(30))                       AS [CliReportingName],
    CAST(NULL AS VARCHAR(30))                       AS [CliContactName],
    CAST(NULL AS INT)                               AS [Address1],
    CAST(NULL AS VARCHAR(1))                        AS [Address2],
    CAST(NULL AS VARCHAR(1))                        AS [Address3],
    CAST(NULL AS VARCHAR(1))                        AS [City],
    CAST(NULL AS VARCHAR(1))                        AS [State],
    CAST(NULL AS VARCHAR(1))                        AS [Zip],
    CAST(NULL AS VARCHAR(1))                        AS [Country],
    CAST(NULL AS VARCHAR(20))                       AS [PhoneMain],
    CAST(NULL AS VARCHAR(20))                       AS [PhoneFax],
    CAST(NULL AS VARCHAR(1))                        AS [PhoneHome],
    CAST(NULL AS VARCHAR(1))                        AS [PhoneMobile],
    CAST(NULL AS VARCHAR(1))                        AS [EMail],
    CAST(NULL AS VARCHAR(1))                        AS [WebSite],

    -- 3. Native Source Columns
    Client_ID,
    Contact,
    How_Related,
    Notes AS Source_Notes
FROM [3818_PCLaw_FD].dbo.vw_Adapter_Relation;

GO


IF object_ID(N'[dbo].[stg_vw_PCLaw_TaskCode]') IS NOT NULL 
           DROP VIEW [dbo].[stg_vw_PCLaw_TaskCode]
GO



CREATE       VIEW [dbo].[stg_vw_PCLaw_TaskCode] AS
SELECT
    -- 1. Standard Tabs3 Adapter Target Fields (TaskCode Loader Requirements)
    TaskListID AS SourceID,
    TaskListNickName AS PHASE_ACTIVITY_ID,
    LEFT(TaskListName, 70) AS TABS3_DESCRIPTION,
    '0' AS TCODE_TRANSLATION,

    -- 2. EXACT 1:1 Juris Database Columns (00006_OH_TaskCodes Schema)
    CAST(TaskListNickName AS NVARCHAR(200)) AS [Code],
    CAST(TaskListName AS NVARCHAR(255))     AS [Description],
    CAST(NULL AS NVARCHAR(MAX))             AS [PhaseCode],
    CAST(NULL AS NVARCHAR(MAX))             AS [TaskCode],
    CAST(NULL AS NVARCHAR(255))             AS [CodeType],
    CAST(TaskListName AS NVARCHAR(255))     AS [Desc],
    CAST(NULL AS NVARCHAR(255))             AS [Restrict],
    CAST(NULL AS NVARCHAR(255))             AS [ActivityReq],

    -- 3. Native PCLaw TaskList Source Columns
    TaskListID,
    TaskListStatus,
    TaskListArea,
    TaskListNickName,
    TaskListName,
    TaskListCategory
FROM [3818_PCLaw_FD].dbo.TaskList;

GO


IF object_ID(N'[dbo].[stg_vw_PCLaw_TransCode]') IS NOT NULL 
           DROP VIEW [dbo].[stg_vw_PCLaw_TransCode]
GO



CREATE       VIEW [dbo].[stg_vw_PCLaw_TransCode] AS
WITH RankedCodes AS (
    SELECT 
        ActivityCodesID,
        ActivityCodesStatus,
        ActivityCodesFlags,
        ActivityCodesNickname,
        ActivityCodesName,
        ActivityCodesRateAmt,
        GLID,
        CASE WHEN ActivityCodesFlags = 4 THEN 'F' ELSE 'E' END AS TCODE_TYPE,
        ROW_NUMBER() OVER (
            PARTITION BY UPPER(LEFT(ActivityCodesNickname, 3)) 
            ORDER BY ActivityCodesNickname
        ) AS AlphaRank
    FROM [3818_PCLaw_FD].dbo.ActCode
)
SELECT
    -- 1. Standard Tabs3 Adapter Target Fields (TransCode Loader Requirements)
    ActivityCodesID AS SourceID,
    ROW_NUMBER() OVER (ORDER BY ActivityCodesNickname) AS TCODE,
    LEFT(ActivityCodesNickname, 3) AS ALPHA_CODE,
    TCODE_TYPE,
    ISNULL(CAST(ActivityCodesRateAmt AS VARCHAR(20)), '0') AS TABS3_RATE,
    '0' AS AMOUNT,
    TCODE_TYPE AS EXP_ADV_FEE_TYPE,
    '' AS COST_TYPE, 
    '' AS COST_DATE, 
    '0' AS NEW_RATE,
    LEFT(ActivityCodesName, 1024) AS [DESC],

    -- 2. EXACT 1:1 Juris Database Columns (00004_OH_ServiceCodes Schema)
    CAST(ActivityCodesNickname AS NVARCHAR(255))           AS [Code],
    TRY_CAST(ActivityCodesRateAmt AS INT)                  AS [Rate],
    CAST(CASE WHEN ActivityCodesFlags = 4 THEN 'F' ELSE 'H' END AS VARCHAR(1)) AS [FlatOrHourly],
    CAST(ActivityCodesName AS NVARCHAR(255))               AS [Description],

    -- 3. Native PCLaw ActCode Source Columns
    ActivityCodesID,
    ActivityCodesStatus,
    ActivityCodesFlags,
    ActivityCodesNickname,
    ActivityCodesName,
    ActivityCodesRateAmt,
    GLID,
    AlphaRank
FROM RankedCodes;

GO


IF object_ID(N'[dbo].[stg_vw_PCLaw_User]') IS NOT NULL 
           DROP VIEW [dbo].[stg_vw_PCLaw_User]
GO



--------------------------------------------------------------------------------
-- 16. User (Mapped from Contact)
--------------------------------------------------------------------------------
CREATE     VIEW [dbo].[stg_vw_PCLaw_User] AS
SELECT 
    SourceID,
    USER_ID,
    USER_NAME,
    USER_CONTACT_ID,
    USER_INIT,
    PASSWORD,
    ACCESS1,
    LOGIN_USER_SW,
    ALT_USER_INIT
FROM dbo.vw_Adapter_User;

GO


IF object_ID(N'[dbo].[stg_vw_PCLaw_Vendor]') IS NOT NULL 
           DROP VIEW [dbo].[stg_vw_PCLaw_Vendor]
GO


-- ============================================================================
-- 5. STAGING VIEW: AP Vendors (Physical Table: APVendLi + AddrInf)
-- ============================================================================
CREATE     VIEW [dbo].[stg_vw_PCLaw_Vendor] AS
SELECT 
    v.APVendorListID                                     AS SourceID,
    CAST(v.APVendorListNickName AS VARCHAR(20))          AS VENDOR_ID,
    CAST(v.APVendorListSortName AS VARCHAR(255))          AS VENDOR_NAME,
    CAST(addr.AddressInfoAddrLine1 AS VARCHAR(255))      AS TABS3_ADDRESS_1,
    CAST(addr.AddressInfoAddrLine2 AS VARCHAR(255))      AS TABS3_ADDRESS_2,
    CAST(addr.AddressInfoCity AS VARCHAR(100))           AS TABS3_CITY,
    CAST(addr.AddressInfoProv AS VARCHAR(50))            AS TABS3_STATE,
    CAST(addr.AddressInfoCode AS VARCHAR(20))            AS TABS3_ZIP,
    CAST(addr.AddressInfoBusPhone AS VARCHAR(50))        AS TABS3_PHONE,
    CAST(v.APVendorListID1099 AS VARCHAR(50))            AS TAX_ID,
    CAST(v.APVendorListType1099 AS VARCHAR(10))          AS INC_1099_SW,
    CAST('Vendor' AS VARCHAR(50))                        AS RecordType,
    CAST(v.APVendorListNickName AS VARCHAR(20))          AS Code,
    CAST(v.APVendorListSortName AS VARCHAR(255))          AS FullName,
    CAST(NULL AS VARCHAR(100))                           AS FirstName,
    CAST(NULL AS VARCHAR(100))                           AS MiddleName,
    CAST(NULL AS VARCHAR(100))                           AS LastName,
    CAST(v.APVendorListSortName AS VARCHAR(255))          AS SortName,
    CAST(NULL AS VARCHAR(100))                           AS Attn,
    CAST(addr.AddressInfoAddrLine1 AS VARCHAR(255))      AS Address1,
    CAST(addr.AddressInfoAddrLine2 AS VARCHAR(255))      AS Address2,
    CAST(NULL AS VARCHAR(255))                           AS Address3,
    CAST(addr.AddressInfoCity AS VARCHAR(100))           AS City,
    CAST(addr.AddressInfoProv AS VARCHAR(50))            AS State,
    CAST(addr.AddressInfoCode AS VARCHAR(20))            AS Zip,
    CAST(addr.AddressInfoCountry AS VARCHAR(50))         AS Country,
    CAST(addr.AddressInfoBusPhone AS VARCHAR(50))        AS PhoneMain,
    CAST(addr.AddressInfoFaxPhone AS VARCHAR(50))        AS PhoneFax,
    CAST(NULL AS VARCHAR(50))                            AS PhoneHome,
    CAST(NULL AS VARCHAR(50))                            AS PhoneMobile,
    CAST(NULL AS VARCHAR(100))                           AS Title,
    CAST(NULL AS NVARCHAR(50))                           AS InfoType,
    CAST(NULL AS VARCHAR(50))                            AS Owner,
    CAST(NULL AS VARCHAR(50))                            AS WorkGroup,
    CAST(addr.AddressInfoWebPage AS VARCHAR(255))        AS WebSite,
    CAST(NULL AS VARCHAR(100))                           AS Reference,
    CAST(addr.AddressInfoInternetAddr AS VARCHAR(255))   AS EMail,
    CAST(v.APVendorListType1099 AS VARCHAR(50))          AS Type1099,
    CAST(v.APVendorListID1099 AS VARCHAR(50))            AS TaxID,
    CAST(NULL AS VARCHAR(50))                            AS Bank,
    CAST(v.APVendorListTerms AS NVARCHAR(100))           AS Terms,
    CAST(NULL AS NVARCHAR(50))                           AS ChkFormat,
    CAST(NULL AS VARCHAR(10))                            AS Combine,
    CAST(NULL AS VARCHAR(20))                            AS DfltCACode,
    CAST(NULL AS VARCHAR(50))                            AS Account,
    CAST(NULL AS VARCHAR(50))                            AS Dept,
    CAST(NULL AS VARCHAR(50))                            AS Location,
    CAST(v.APVendorListNotes AS VARCHAR(MAX))            AS Notes,
    CAST(NULL AS VARCHAR(50))                            AS JobTitle,
    CAST(NULL AS VARCHAR(50))                            AS Suffix,
    CASE WHEN v.APVendorListStatus = 1 THEN 'Y' ELSE 'N' END AS Active,
    CAST(v.APVendorListID AS INT)                        AS Identifier,
    CAST(NULL AS CHAR(1))                                AS VenTermsType,
    CAST(NULL AS VARCHAR(100))                           AS VenTermsDesc,
    CAST(NULL AS VARCHAR(100))                           AS BankDesc,
    CAST(v.APVendorListNickName AS VARCHAR(20))          AS VENDOR,
    CAST(v.APVendorListSortName AS VARCHAR(255))          AS NAME,
    CAST(v.APVendorListSortName AS VARCHAR(255))          AS ALPHA_SEARCH,
    CAST(v.APVendorListID1099 AS VARCHAR(50))            AS FED_ID,
    CASE WHEN v.APVendorListStatus = 0 THEN 'Y' ELSE 'N' END AS INACTIVE,
    CAST(NULL AS VARCHAR(255))                           AS ALT_EMAIL_ADDRESS,
    CAST(NULL AS VARCHAR(255))                           AS ALT_ADDR1,
    CAST(NULL AS VARCHAR(255))                           AS ALT_ADDR2,
    CAST(NULL AS VARCHAR(255))                           AS ALT_ADDR3,
    CAST(NULL AS VARCHAR(100))                           AS ALT_CITY,
    CAST(NULL AS VARCHAR(50))                            AS ALT_STATE,
    CAST(NULL AS VARCHAR(50))                            AS ALT_COUNTRY,
    CAST(NULL AS VARCHAR(20))                            AS ALT_ZIP,
    CAST(NULL AS VARCHAR(50))                            AS ALT_PHONE
FROM dbo.APVendLi v
LEFT JOIN dbo.AddrInf addr 
    ON v.APVendorListPersonID = addr.AddressID;

GO


IF object_ID(N'[dbo].[vw_Adapter_Category]') IS NOT NULL 
           DROP VIEW [dbo].[vw_Adapter_Category]
GO

CREATE     VIEW [dbo].[vw_Adapter_Category] AS
WITH CategoryCTE AS (
    SELECT
        ROW_NUMBER() OVER (ORDER BY AreaOfLawID) AS SourceID,
        TRY_CAST(AreaOfLawID AS INT)              AS CATEGORY_NUMBER,
        LEFT(LTRIM(RTRIM(AreaOfLawName)), 30)     AS DESCRIPTION,
        ''                                        AS CODE_SET
    FROM dbo.AreaLaw
    WHERE AreaOfLawStatus = 0 -- Active records in PCLaw
)
SELECT * FROM CategoryCTE;

GO


IF object_ID(N'[dbo].[vw_Adapter_User]') IS NOT NULL 
           DROP VIEW [dbo].[vw_Adapter_User]
GO

CREATE VIEW dbo.vw_Adapter_User AS
WITH UserCte AS (
    -- Unfiltered (ALL of dbo.LawInf, active or not) - kept in sync with
    -- vw_Adapter_TimeKeeper's own population (also unfiltered as of this
    -- fix) so every Timekeeper record has a matching System User by the
    -- same LawyerID, and vice versa. Was WHERE LawInfStatus = 0
    -- (active-only, 27 rows) - restricting User but not Timekeeper caused
    -- the two files to fall out of sync.
    SELECT
        LawyerID                                     AS SourceID,
        LEFT(LTRIM(RTRIM(LawInfInitials)), 10)       AS USER_ID,
        LEFT(LTRIM(RTRIM(LawInfLawyerName)), 255)    AS USER_NAME,
        ''                                           AS USER_CONTACT_ID,
        LEFT(LTRIM(RTRIM(LawInfInitials)), 3)        AS USER_INIT,
        ''                                           AS PASSWORD,
        ''                                           AS ACCESS1,
        'Y'                                          AS LOGIN_USER_SW,
        ''                                           AS ALT_USER_INIT
    FROM dbo.LawInf
)
SELECT * FROM UserCte;

GO


IF object_ID(N'[dbo].[vw_Adapter_Client]') IS NOT NULL 
           DROP VIEW [dbo].[vw_Adapter_Client]
GO

CREATE VIEW [dbo].[vw_Adapter_Client] AS
WITH ClientCTE AS (
    SELECT
        ROW_NUMBER() OVER (ORDER BY m.[Matter-Key (Do not change)]) AS SourceID,
        m.[Matter-Key (Do not change)]               AS MatterKey,
        m.[Matter Name]                             AS MatterName,
        m.[Client_No]                               AS Client,

        -- Switched source from MatterInfoMatterNum to [Matter File #]:
        -- MatterInfoMatterNum has 747 corrupted rows ("A*" prefix + trailing
        -- junk, e.g. "A*10013-002         1"); [Matter File #] holds the
        -- same real clientnum-matternum already clean for those rows
        -- (verified live: e.g. "10013-002"). Only mls-001/mls-002/Prospect
        -- remain non-numeric in [Matter File #] too, since those are
        -- genuine administrative placeholders, not real matters.
        m.[Matter File #]                           AS Matter,

        REPLACE(m.[Matter File #], '-', '.')         AS TABS3_CLIENT_ID,

        LEFT(m.[Notes], 1024)                       AS MatDescription,
        LEFT(m.[Bill_Memos], 1024)                  AS MatRemarks,

        -- Primary Client Details
        m.[Display-Name]                            AS c_CliReportingName,
        CONCAT(m.[Contact First Name], ' ', m.[Contact Last Name]) AS c_CliContactName,
        m.[Display-Name]                            AS c_BilAdrName,

        -- Fix 2: Join real billing address fields from 03_All_Billing_Addresses
        addr.Billing1_Address1                      AS c_Address1,
        addr.Billing1_Address2                      AS c_Address2,
        NULL                                        AS c_Address3,
        addr.Billing1_City                          AS c_City,
        addr.Billing1_Province                      AS c_State,
        addr.Billing1_Postal                        AS c_Zip,
        addr.Billing1_Country                       AS c_Country,
        addr.Billing1_WorkPhone                     AS c_PhoneMain,
        addr.Billing1_FaxPhone                      AS c_PhoneFax,
        addr.Billing1_HomePhone                     AS c_PhoneHome,
        addr.Billing1_CellPhone                     AS c_PhoneMobile,
        addr.Billing1_Email                         AS c_EMail,
        NULL                                        AS c_WebSite,

        m.[Matter Open Date]                        AS c_DateOpened,
        CAST(m.[MatterInfoDefRateType] AS VARCHAR)  AS c_RateCode,
        NULL                                        AS c_DiscountPercent,

        -- Required XML Alt BillTo Placeholders
        NULL                                        AS alt1_BillTo,
        addr.Billing2_Address1                      AS alt1_Address1,
        addr.Billing2_Address2                      AS alt1_Address2,
        addr.Billing2_City                          AS alt1_City,
        addr.Billing2_Province                      AS alt1_State,
        addr.Billing2_Postal                        AS alt1_Zip,
        addr.Billing2_Country                       AS alt1_Country,
        addr.Billing2_WorkPhone                     AS alt1_PhoneMain,
        addr.Billing2_FaxPhone                      AS alt1_PhoneFax
    FROM dbo.[02_Matter] m
    LEFT JOIN dbo.[03_All_Billing_Addresses] addr
           ON m.[Matter-Key (Do not change)] = addr.MatterID
)
SELECT * FROM ClientCTE;

GO


IF object_ID(N'[dbo].[vw_Adapter_Fee]') IS NOT NULL 
           DROP VIEW [dbo].[vw_Adapter_Fee]
GO
CREATE   VIEW dbo.vw_Adapter_Fee AS
WITH FeeCTE AS (
    SELECT
        ROW_NUMBER() OVER (ORDER BY t.[Time-Key])               AS SourceID,
        REPLACE(t.MatterFileNumberOrig, '-', '.')               AS CLIENT_ID,
        CAST(t.[Time-Key] AS VARCHAR(50))                      AS REF_NUM,
        
        -- Date Formatting
        CASE 
            WHEN LEN(t.TimeEntryDate) = 8 
            THEN STUFF(STUFF(CAST(t.TimeEntryDate AS VARCHAR), 5, 0, '-'), 8, 0, '-')
            ELSE ISNULL(t.[Date], '')
        END AS [DATE],
        
        ISNULL(NULLIF(t.ActivityCode, ''), '1')                 AS TCODE,
        0                                                       AS TCODE_TYPE,
        CAST(ISNULL(t.Amount, 0) AS DECIMAL(18,2))              AS AMOUNT,
        ''                                                      AS HOLD,
        'F'                                                     AS SOURCE,
        LEFT(ISNULL(t.[Timekeeper-Name], ''), 10)               AS USER_ID,
        
        CASE 
            WHEN LEN(t.TimeEntryDate) = 8 
            THEN STUFF(STUFF(CAST(t.TimeEntryDate AS VARCHAR), 5, 0, '-'), 8, 0, '-')
            ELSE ISNULL(t.[Date], '')
        END AS CREATE_DATE,
        
        ''                                                      AS CREATE_TIME,
        ISNULL(t.[Timekeeper-Name], '1')                       AS TIMEKEEPER,
        '' AS BILL_CODE, '' AS RATE_CODE,
        '0'                                                     AS SALES_TAX,
        ISNULL(t.TaskCode, '')                                  AS PHASE_TASK,
        ISNULL(t.ActivityCode, '')                              AS ACTIVITY,
        CAST(ISNULL(t.Rate, 0) AS DECIMAL(18,2))                AS RATE,
        CAST(ISNULL(t.[Total-Billed-Hours], 0) AS DECIMAL(18,2)) AS HOURS,
        ''                                                      AS CATEGORY,
        CAST(ISNULL(t.[Total-Billed-Hours], 0) AS DECIMAL(18,2)) AS WORKED_HOURS,
        ''                                                      AS LOCATION,
        RIGHT(SPACE(20) + '0', 20)                              AS GL_CHECK_NUM,
        LEFT(ISNULL(t.Description, ''), 1024)                  AS DESCRIPTION
    FROM dbo.[14_Time] t
)
SELECT * FROM FeeCTE;

GO


IF object_ID(N'[dbo].[vw_Adapter_TrustAndRetainer]') IS NOT NULL 
           DROP VIEW [dbo].[vw_Adapter_TrustAndRetainer]
GO
CREATE   VIEW dbo.vw_Adapter_TrustAndRetainer AS
WITH TrustCTE AS (
    SELECT
        ROW_NUMBER() OVER (ORDER BY t.[Entry#])                        AS SourceID,
        REPLACE(ISNULL(t.MatterNumberOrig, t.[Matter File#]), '-', '.') AS CLIENT_ID,
        CAST(t.[Entry#] AS VARCHAR(50))                                AS REF_NUM,
        
        -- Date Formatting
        CASE 
            WHEN ISDATE(t.[Transaction Date]) = 1 
            THEN CONVERT(VARCHAR(10), CAST(t.[Transaction Date] AS DATE), 120)
            WHEN LEN(CAST(t.TranIndexDate AS VARCHAR(20))) = 8 AND ISNUMERIC(CAST(t.TranIndexDate AS VARCHAR(20))) = 1
            THEN STUFF(STUFF(CAST(t.TranIndexDate AS VARCHAR(20)), 5, 0, '-'), 8, 0, '-')
            ELSE ISNULL(t.[Transaction Date], '')
        END AS [DATE],

        LEFT(ISNULL(t.[Transaction Type], 'Trust'), 20)                AS TYPE,
        CAST(ISNULL(t.Amount, 0) AS DECIMAL(18,2))                     AS AMOUNT,
        LEFT(ISNULL(t.Payee, ISNULL(t.[Client Name], '')), 100)        AS PAYEE_PAYOR,
        LEFT(ISNULL(t.[Reference #], ''), 20)                          AS CHECK_NUM,
        LEFT(ISNULL(t.Memo, ISNULL(t.TBankAllocInfExplanation, '')), 1024) AS DESCRIPTION,
        LEFT(ISNULL(t.[Account#], ISNULL(t.[Bank Name], '')), 50)      AS BANK_ACCT
    FROM dbo.[26_Trust_Transactions] t
)
SELECT * FROM TrustCTE;

GO


IF object_ID(N'[dbo].[vw_Adapter_TimeKeeper]') IS NOT NULL 
           DROP VIEW [dbo].[vw_Adapter_TimeKeeper]
GO

CREATE VIEW dbo.vw_Adapter_TimeKeeper AS
WITH RankedRates AS (
    SELECT LawyerID, RateID, LawRateAmount,
           ROW_NUMBER() OVER (PARTITION BY LawyerID, RateID ORDER BY tbl_PK_id DESC) AS rn
    FROM dbo.LawRate
    WHERE RateID BETWEEN 1 AND 6
),
LawyerRates AS (
    SELECT LawyerID,
           MAX(CASE WHEN RateID = 1 THEN LawRateAmount END) AS Rate1,
           MAX(CASE WHEN RateID = 2 THEN LawRateAmount END) AS Rate2,
           MAX(CASE WHEN RateID = 3 THEN LawRateAmount END) AS Rate3,
           MAX(CASE WHEN RateID = 4 THEN LawRateAmount END) AS Rate4,
           MAX(CASE WHEN RateID = 5 THEN LawRateAmount END) AS Rate5,
           MAX(CASE WHEN RateID = 6 THEN LawRateAmount END) AS Rate6
    FROM RankedRates
    WHERE rn = 1
    GROUP BY LawyerID
),
TimeKeeperCTE AS (
    -- Unfiltered (ALL of dbo.LawInf, active or not) - a matter's
    -- MatterInfoRespLwyr/MatterInfoRefLwyr can reference ANY lawyer PCLaw
    -- has ever recorded, not just currently-active ones (confirmed live:
    -- real clients have a Primary Timekeeper/Matter Owner who is no
    -- longer marked active). Restricting to LawInfStatus = 0 caused
    -- PRIM_TKPR to silently fall back to timekeeper #1 for those matters.
    -- This same unfiltered population/ordering must be mirrored by every
    -- other inline "ROW_NUMBER() OVER (ORDER BY LawyerID) AS TIMEKEEPER
    -- FROM dbo.LawInf" subquery elsewhere in AdapterConfig.xml (Fee,
    -- Cost, Statement, StatementDetail, WriteOff family, LedgerAllocation,
    -- RESP_ATTY, Client's PRIM_TKPR) - otherwise the same LawyerID gets a
    -- different TIMEKEEPER number in different files.
    SELECT
        l.LawyerID                                          AS SourceID,
        ROW_NUMBER() OVER (ORDER BY l.LawyerID)             AS EMPL,
        LEFT(LTRIM(RTRIM(l.LawInfLawyerName)), 50)          AS NAME,
        LEFT(LTRIM(RTRIM(l.LawInfInitials)), 10)            AS [USER],
        CAST(ISNULL(r.Rate1, 0) AS DECIMAL(10,2))           AS RATE1,
        CAST(ISNULL(r.Rate2, 0) AS DECIMAL(10,2))           AS RATE2,
        CAST(ISNULL(r.Rate3, 0) AS DECIMAL(10,2))           AS RATE3,
        CAST(ISNULL(r.Rate4, 0) AS DECIMAL(10,2))           AS RATE4,
        CAST(ISNULL(r.Rate5, 0) AS DECIMAL(10,2))           AS RATE5,
        CAST(ISNULL(r.Rate6, 0) AS DECIMAL(10,2))           AS RATE6,
        '01'                                                AS [LEVEL]
    FROM dbo.LawInf l
    LEFT JOIN LawyerRates r ON l.LawyerID = r.LawyerID
)
SELECT * FROM TimeKeeperCTE;

GO


IF object_ID(N'[dbo].[vw_Adapter_Contacts]') IS NOT NULL 
           DROP VIEW [dbo].[vw_Adapter_Contacts]
GO
CREATE   VIEW dbo.vw_Adapter_Contacts AS
WITH ContactCTE AS (
    SELECT
        Identifier                                                AS SourceID,
        Identifier                                                AS Identifier,
        CAST([Client Number] AS VARCHAR(50))                      AS ClientCode,
        LEFT(ISNULL([Display-Name], [Company (Entity)]), 255)     AS FullName,
        CAST(Identifier AS VARCHAR(50))                           AS RP_Key,
        LEFT(ISNULL([First Name], ''), 100)                      AS FirstName,
        LEFT(ISNULL(MiddleName, ''), 50)                          AS Middle,
        LEFT(ISNULL([Last Name], ''), 100)                       AS LastName,
        LEFT(ISNULL(Address1, ''), 255)                           AS Address1,
        LEFT(ISNULL(Address2, ''), 255)                           AS Address2,
        ''                                                        AS Address3,
        LEFT(ISNULL(City, ''), 100)                               AS City,
        LEFT(ISNULL(State, ''), 50)                               AS State,
        LEFT(ISNULL(Zip, ''), 20)                                 AS Zip,
        LEFT(ISNULL(Country, ''), 100)                            AS Country,
        LEFT(ISNULL([Work Phone], ''), 50)                        AS PhoneMain,
        LEFT(ISNULL(Fax, ''), 50)                                 AS PhoneFax,
        LEFT(ISNULL([Home-Phone], ''), 50)                        AS PhoneHome,
        LEFT(ISNULL([Cell Phone], ''), 50)                        AS PhoneMobile,
        LEFT(ISNULL([Email Address], ''), 255)                    AS EMail,
        ''                                                        AS WebSite,
        LEFT(ISNULL(Notes, ''), 1024)                             AS Notes,
        
        -- Alt 1 Placeholders
        '' AS alt1_BillTo, '' AS alt1_Address1, '' AS alt1_Address2,
        '' AS alt1_City,   '' AS alt1_State,    '' AS alt1_Zip,
        '' AS alt1_Country,'' AS alt1_PhoneMain,'' AS alt1_PhoneFax,

        -- Alt 2 Placeholders
        '' AS alt2_BillTo, '' AS alt2_Address1, '' AS alt2_Address2,
        '' AS alt2_City,   '' AS alt2_State,    '' AS alt2_Zip,
        '' AS alt2_Country,'' AS alt2_PhoneMain,'' AS alt2_PhoneFax,

        -- Client / Vendor Flags
        CASE WHEN [Contact Type] = 'Client' THEN 'True' ELSE 'False' END AS ISClientSW,
        CASE WHEN [Contact Type] = 'Vendor' THEN 'True' ELSE 'False' END AS IsVendorSW
    FROM dbo.[01_Contact]
)
SELECT * FROM ContactCTE;

GO


IF object_ID(N'[dbo].[vw_Adapter_TransCode]') IS NOT NULL 
           DROP VIEW [dbo].[vw_Adapter_TransCode]
GO
CREATE   VIEW dbo.vw_Adapter_TransCode AS
WITH RankedCodes AS (
    SELECT
        id AS PCLaw_ID,
        Expense_Code,
        Expense_Code_Name,
        [Unit Price],
        CASE 
            WHEN Categorization LIKE '%Time%' THEN 'F' 
            ELSE 'E' 
        END AS TCODE_TYPE,
        ROW_NUMBER() OVER (
            PARTITION BY UPPER(LEFT(Expense_Code, 3)) 
            ORDER BY id
        ) AS AlphaRank
    FROM dbo.[13_Explanation_Codes]
),
TransCodeCTE AS (
    SELECT
        ROW_NUMBER() OVER (ORDER BY PCLaw_ID)         AS SourceID,
        ROW_NUMBER() OVER (ORDER BY PCLaw_ID)         AS TCODE,
        LEFT(Expense_Code, 3)                         AS ALPHA_CODE,
        TCODE_TYPE,
        CAST(ISNULL([Unit Price], 0) AS VARCHAR(20))  AS RATE,
        '0'                                           AS AMOUNT,
        TCODE_TYPE                                    AS EXP_ADV_FEE_TYPE,
        ''                                            AS COST_TYPE,
        ''                                            AS COST_DATE,
        '0'                                           AS NEW_RATE,
        LEFT(ISNULL(Expense_Code_Name, ''), 1024)     AS [DESC]
    FROM RankedCodes
    WHERE AlphaRank = 1 -- De-duplicates so 3-char Alpha code is unique for Tabs3
)
SELECT * FROM TransCodeCTE;

GO


IF object_ID(N'[dbo].[vw_Adapter_TaskCode]') IS NOT NULL 
           DROP VIEW [dbo].[vw_Adapter_TaskCode]
GO
CREATE   VIEW dbo.vw_Adapter_TaskCode AS
WITH DistinctTasks AS (
    SELECT DISTINCT
        ISNULL(LTRIM(RTRIM(TaskListNickName)), '') AS Task_Code,
        ISNULL(LTRIM(RTRIM(TaskListName)), '')     AS Task_Name
    FROM dbo.TaskList
    WHERE TASKLISTStatus = 0
      AND LEN(LTRIM(RTRIM(ISNULL(TaskListNickName, '')))) > 0
),
TaskCodeCTE AS (
    SELECT
        ROW_NUMBER() OVER (ORDER BY dt.Task_Code)   AS SourceID,
        LEFT(dt.Task_Code, 20)                     AS PHASE_ACTIVITY_ID,
        LEFT(dt.Task_Name, 70)                     AS DESCRIPTION,
        '0'                                        AS TCODE_TRANSLATION
    FROM DistinctTasks dt
)
SELECT * FROM TaskCodeCTE;

GO


IF object_ID(N'[dbo].[vw_Adapter_ClientRate]') IS NOT NULL 
           DROP VIEW [dbo].[vw_Adapter_ClientRate]
GO
CREATE   VIEW dbo.vw_Adapter_ClientRate AS
WITH RatesCTE AS (
    SELECT
        MatterID,
        MatterFileNumber,
        REPLACE(MatterFileNumber, '-', '.') AS client_id,
        LawInfInitials                      AS timekeeper,
        ISNULL(LawRateAmount, 0)            AS rate,
        ROW_NUMBER() OVER (
            PARTITION BY MatterID 
            ORDER BY LawyerID
        )                                  AS rn_per_matter
    FROM dbo.[09_Matterwise_Timekeeper_Rate]
    WHERE LawRateAmount > 0
),
ClientRateCTE AS (
    SELECT
        ROW_NUMBER() OVER (ORDER BY MatterID, timekeeper) AS sourceid,
        client_id,
        'N'                                               AS shared_switch,
        ''                                                AS shared_client_id,
        CASE WHEN rn_per_matter = 1 THEN 'Y' ELSE 'N' END AS first_record,
        timekeeper,
        CAST(rate AS DECIMAL(10,2))                       AS rate,
        0                                                 AS new_rate,
        ''                                                AS fee_date
    FROM RatesCTE
)
SELECT * FROM ClientRateCTE;

GO


IF object_ID(N'[dbo].[vw_Adapter_ClientCustomField]') IS NOT NULL 
           DROP VIEW [dbo].[vw_Adapter_ClientCustomField]
GO
CREATE   VIEW dbo.vw_Adapter_ClientCustomField AS
WITH ClientPMCTE AS (
    SELECT
        ROW_NUMBER() OVER (ORDER BY m.[Matter-Key (Do not change)]) AS SourceID,
        REPLACE(m.[MatterInfoMatterNum], '-', '.')                   AS CLIENT_ID,
        LEFT(ISNULL(m.[Notes], ''), 1024)                           AS COMMENTS,
        ''                                                          AS Employer
    FROM dbo.[02_Matter] m
)
SELECT * FROM ClientPMCTE;

GO


IF object_ID(N'[dbo].[vw_Adapter_Relation]') IS NOT NULL 
           DROP VIEW [dbo].[vw_Adapter_Relation]
GO
CREATE   VIEW dbo.vw_Adapter_Relation AS
WITH RelationCTE AS (
    SELECT
        ROW_NUMBER() OVER (ORDER BY m.[Matter-Key (Do not change)]) AS SourceID,
        REPLACE(m.[MatterInfoMatterNum], '-', '.')                   AS Client_ID,
        CAST(m.ContactID AS VARCHAR(50))                            AS Contact,
        'Client'                                                    AS How_Related,
        ''                                                          AS Notes
    FROM dbo.[02_Matter] m
    WHERE m.ContactID IS NOT NULL
)
SELECT * FROM RelationCTE;

GO


IF object_ID(N'[dbo].[vw_Adapter_Vendors]') IS NOT NULL 
           DROP VIEW [dbo].[vw_Adapter_Vendors]
GO
CREATE   VIEW dbo.vw_Adapter_Vendors AS
WITH VendorsCTE AS (
    SELECT
        ROW_NUMBER() OVER (ORDER BY v.APVendorListPersonID)     AS SourceID,
        RIGHT(SPACE(9) + CAST(v.APVendorListPersonID AS VARCHAR(9)), 9) AS VENDOR,
        LEFT(ISNULL(v.[Print-As], ISNULL(v.Company, CONCAT(v.[First-Name], ' ', v.[Last-Name]))), 50) AS NAME,
        UPPER(LEFT(ISNULL(v.Company, v.[Last-Name]), 30))       AS ALPHA_SEARCH,
        '1'                                                     AS ADDR_NO,
        ''                                                      AS CONTACT,
        '1'                                                     AS EMAIL_ADDR_NO,
        ''                                                      AS VENDOR_ACCT,
        LEFT(ISNULL(v.TIN, ''), 20)                             AS FED_ID,
        '' AS DISC_PERC, '' AS ONE_CHECK, '' AS MISC_VENDOR,
        '' AS DISC_DAYS, '' AS GRACE_PERIOD, '' AS DUE_DAYS,
        0                                                       AS LAST_REF_NUM,
        ''                                                      AS INACTIVE,
        ''                                                      AS CHECKS_TO_POST,
        LEFT(ISNULL(v.EmailAddress, ''), 255)                   AS ALT_EMAIL_ADDRESS,
        ''                                                      AS PHONE_SRC,
        LEFT(ISNULL(v.Address1, ''), 255)                       AS ALT_ADDR1,
        LEFT(ISNULL(v.Address2, ''), 255)                       AS ALT_ADDR2,
        ''                                                      AS ALT_ADDR3,
        LEFT(ISNULL(v.City, ''), 100)                           AS ALT_CITY,
        LEFT(ISNULL(v.State, ''), 50)                           AS ALT_STATE,
        LEFT(ISNULL(v.Country, ''), 100)                        AS ALT_COUNTRY,
        LEFT(ISNULL(v.Zip, ''), 20)                             AS ALT_ZIP,
        ''                                                      AS ALT_CONTACT,
        LEFT(ISNULL(v.Phone, ''), 50)                           AS ALT_PHONE
    FROM dbo.[08_Vendors] v
)
SELECT * FROM VendorsCTE;

GO


IF object_ID(N'[dbo].[vw_Adapter_Cost]') IS NOT NULL 
           DROP VIEW [dbo].[vw_Adapter_Cost]
GO
CREATE   VIEW dbo.vw_Adapter_Cost AS
WITH CombinedCosts AS (
    SELECT 
        [Expense-Key]                                           AS Raw_ID,
        REPLACE(MatterFileNumberOrig, '-', '.')                 AS CLIENT_ID,
        CAST([Expense-Key] AS VARCHAR(50))                      AS REF_NUM,
        
        -- Date Formatting
        CASE 
            WHEN ISDATE([Date]) = 1 THEN CONVERT(VARCHAR(10), CAST([Date] AS DATE), 120)
            ELSE ISNULL([Date], '')
        END AS [DATE],
        
        ISNULL(NULLIF(ExpenseCode, ''), '0')                    AS TCODE,
        0                                                       AS TCODE_TYPE,
        CAST(ISNULL(Amount, 0) AS DECIMAL(18,2))                AS AMOUNT,
        ''                                                      AS HOLD,
        'E'                                                     AS SOURCE,
        LEFT(ISNULL([Timekeeper-Name], ''), 10)                 AS USER_ID,
        
        CASE 
            WHEN ISDATE([Date]) = 1 THEN CONVERT(VARCHAR(10), CAST([Date] AS DATE), 120)
            ELSE ISNULL([Date], '')
        END AS CREATE_DATE,
        
        ''                                                      AS CREATE_TIME,
        1                                                       AS TIMEKEEPER,
        '' AS BILL_CODE, '' AS RATE_CODE,
        CASE WHEN [Taxable/Non-Taxable] = 'Taxable' THEN '1' ELSE '0' END AS SALES_TAX,
        ''                                                      AS PHASE_TASK,
        ''                                                      AS ACTIVITY,
        'E'                                                     AS EXPENSE_ADVANCE,
        CAST(ISNULL(Amount, 0) AS DECIMAL(18,2))                AS ORIGINAL_AMT,
        ''                                                      AS COST_TYPE,
        CAST(ISNULL(Quantity, 1) AS DECIMAL(18,4))              AS UNITS,
        CAST(ISNULL(Price, Amount) AS DECIMAL(18,4))            AS RATE,
        '' AS MIRROR_SEQ_NO, '' AS QBEDITSEQ, '' AS QBTXNID,
        LEFT(ISNULL([Paid To], ''), 100)                        AS QBVENDOR,
        '' AS QBACCT, '' AS ORIG_TRANS_SEQ_NO,
        RIGHT(SPACE(20) + '0', 20)                              AS GL_CHECK_NUM,
        LEFT(ISNULL(Description, ''), 1024)                    AS DESCRIPTION
    FROM dbo.[16_All_EXP_verify]
),
CostCTE AS (
    SELECT
        ROW_NUMBER() OVER (ORDER BY Raw_ID) AS SourceID,
        CLIENT_ID,
        REF_NUM,
        [DATE],
        TCODE,
        TCODE_TYPE,
        AMOUNT,
        HOLD,
        SOURCE,
        USER_ID,
        CREATE_DATE,
        CREATE_TIME,
        TIMEKEEPER,
        BILL_CODE,
        RATE_CODE,
        SALES_TAX,
        PHASE_TASK,
        ACTIVITY,
        EXPENSE_ADVANCE,
        ORIGINAL_AMT,
        COST_TYPE,
        UNITS,
        RATE,
        MIRROR_SEQ_NO,
        QBEDITSEQ,
        QBTXNID,
        QBVENDOR,
        QBACCT,
        ORIG_TRANS_SEQ_NO,
        GL_CHECK_NUM,
        DESCRIPTION
    FROM CombinedCosts
)
SELECT * FROM CostCTE;

GO


IF object_ID(N'[dbo].[vw_Adapter_Payment]') IS NOT NULL 
           DROP VIEW [dbo].[vw_Adapter_Payment]
GO
CREATE   VIEW dbo.vw_Adapter_Payment AS
WITH PaymentCTE AS (
    SELECT
        ROW_NUMBER() OVER (ORDER BY p.Entry_Number, p.Invoice_Number) AS SourceID,
        REPLACE(p.Matter_Number, '-', '.')                              AS CLIENT_ID,
        p.Invoice_Number                                               AS INVOICE,
        
        -- Safe conversion handling integer/bigint dates
        CASE 
            WHEN LEN(CAST(p.[Date] AS VARCHAR(20))) = 8 AND ISNUMERIC(CAST(p.[Date] AS VARCHAR(20))) = 1
            THEN STUFF(STUFF(CAST(p.[Date] AS VARCHAR(20)), 5, 0, '-'), 8, 0, '-')
            WHEN ISDATE(CAST(p.[Date] AS VARCHAR(50))) = 1 
            THEN CONVERT(VARCHAR(10), CAST(p.[Date] AS DATETIME), 120)
            ELSE ISNULL(CAST(p.[Date] AS VARCHAR(50)), '')
        END AS [DATE],
        
        'P'                                                            AS PAYMENT_TYPE,
        LEFT(ISNULL(CAST(p.Payment_Number AS VARCHAR(50)), ''), 20)    AS CHECK_NUM,
        LEFT(ISNULL(p.[Description], 'Payment Allocation'), 100)       AS DESCR,
        CAST(ISNULL(p.Amount, 0) + ISNULL(p.Tax, 0) + ISNULL(p.Sales_Tax, 0) AS DECIMAL(18,2)) AS PAYMENT_AMT,
        CAST(CASE WHEN p.[Type] = 'Fee' THEN ISNULL(p.Amount, 0) ELSE 0 END AS DECIMAL(18,2))    AS FEES,
        CAST(CASE WHEN p.[Type] = 'Disb' THEN ISNULL(p.Amount, 0) ELSE 0 END AS DECIMAL(18,2))   AS COSTS,
        CAST(ISNULL(p.Tax, 0) AS DECIMAL(18,2))                        AS TAX,
        0                                                              AS SALES_TAX
    FROM dbo.[39_All_Invoice_Payment_Allocation] p
)
SELECT * FROM PaymentCTE;

GO


IF object_ID(N'[dbo].[vw_Adapter_StatementGroup]') IS NOT NULL 
           DROP VIEW [dbo].[vw_Adapter_StatementGroup]
GO
CREATE   VIEW dbo.vw_Adapter_StatementGroup AS
WITH InvoiceAggregated AS (
    SELECT
        b.[Invoice#]                                                     AS INVOICE,
        REPLACE(ISNULL(b.MatterNumberOrig, b.[MatterFile#]), '-', '.')   AS CLIENT_ID,
        
        -- Date Conversion for integer dates (YYYYMMDD)
        MAX(
            CASE 
                WHEN LEN(CAST(b.InvoiceDate AS VARCHAR(20))) = 8 AND ISNUMERIC(CAST(b.InvoiceDate AS VARCHAR(20))) = 1
                THEN STUFF(STUFF(CAST(b.InvoiceDate AS VARCHAR(20)), 5, 0, '-'), 8, 0, '-')
                ELSE ISNULL(CAST(b.InvoiceDate AS VARCHAR(50)), '')
            END
        ) AS [DATE],
        
        SUM(CASE WHEN b.[Type] = 'Fee' THEN ISNULL(b.Amount, 0) ELSE 0 END)   AS FEES,
        SUM(CASE WHEN b.[Type] = 'Disb' THEN ISNULL(b.Amount, 0) ELSE 0 END)  AS COSTS,
        0.00                                                                  AS TAX,
        SUM(ISNULL(b.Amount, 0))                                              AS TOTAL
    FROM dbo.[37_All_InvoiceBreakdown] b
    WHERE b.[Invoice#] IS NOT NULL
    GROUP BY b.[Invoice#], REPLACE(ISNULL(b.MatterNumberOrig, b.[MatterFile#]), '-', '.')
),
StatementCTE AS (
    SELECT
        ROW_NUMBER() OVER (ORDER BY INVOICE, CLIENT_ID) AS SourceID,
        CLIENT_ID,
        INVOICE,
        [DATE],
        'INV'                                           AS TYPE,
        CAST(FEES AS DECIMAL(18,2))                     AS FEES,
        CAST(COSTS AS DECIMAL(18,2))                    AS COSTS,
        CAST(TAX AS DECIMAL(18,2))                      AS TAX,
        CAST(TOTAL AS DECIMAL(18,2))                    AS TOTAL,
        CAST(0.00 AS DECIMAL(18,2))                     AS PAYMENTS,
        CAST(TOTAL AS DECIMAL(18,2))                    AS BALANCE,
        'O'                                             AS STATUS
    FROM InvoiceAggregated
)
SELECT * FROM StatementCTE;

GO


IF object_ID(N'[dbo].[vw_Adapter_AccountsPayable]') IS NOT NULL 
           DROP VIEW [dbo].[vw_Adapter_AccountsPayable]
GO

CREATE     VIEW [dbo].[vw_Adapter_AccountsPayable] AS
WITH AP_CTE AS (
    SELECT
        ROW_NUMBER() OVER (ORDER BY ap.[Accounts Payable Identifier]) AS SourceID,
        LEFT(ISNULL(ap.[Payee], ''), 50)                              AS VENDOR,
        LEFT(ISNULL(ap.[Reference #], CAST(ap.[Accounts Payable Identifier] AS VARCHAR(50))), 20) AS INVOICE,
        
        -- Date formatting for integer dates (YYYYMMDD)
        CASE 
            WHEN LEN(CAST(ap.[Bill Date] AS VARCHAR(20))) = 8 AND ISNUMERIC(CAST(ap.[Bill Date] AS VARCHAR(20))) = 1
            THEN STUFF(STUFF(CAST(ap.[Bill Date] AS VARCHAR(20)), 5, 0, '-'), 8, 0, '-')
            ELSE ISNULL(CAST(ap.[Bill Date] AS VARCHAR(50)), '')
        END AS INVOICE_DATE,

        CASE 
            WHEN LEN(CAST(ap.[Due Date] AS VARCHAR(20))) = 8 AND ISNUMERIC(CAST(ap.[Due Date] AS VARCHAR(20))) = 1
            THEN STUFF(STUFF(CAST(ap.[Due Date] AS VARCHAR(20)), 5, 0, '-'), 8, 0, '-')
            ELSE ISNULL(CAST(ap.[Due Date] AS VARCHAR(50)), '')
        END AS DUE_DATE,

        LEFT(ISNULL(ap.[Firm Expense Description], ISNULL(ap.[Memo], '')), 1024) AS DESCRIPTION,
        CAST(ISNULL(ap.[Total Bill Amount], 0) AS DECIMAL(18,2))       AS AMOUNT,
        CAST(ISNULL(ap.[Payment_Amount_B4CutOff], 0) AS DECIMAL(18,2)) AS PAID_AMOUNT,
        CAST(ISNULL(ap.[Total Outstanding], 0) AS DECIMAL(18,2))      AS BALANCE,
        CASE 
            WHEN ISNULL(ap.[Total Outstanding], 0) <= 0.01 THEN 'P' 
            ELSE 'O' 
        END AS STATUS
    FROM dbo.[18_AP_Invoices] ap
)
SELECT * FROM AP_CTE;

GO


IF object_ID(N'[dbo].[Zzzz_vMatter]') IS NOT NULL 
           DROP VIEW [dbo].[Zzzz_vMatter]
GO

CREATE   VIEW [dbo].[Zzzz_vMatter] AS SELECT MatterInfoStatus, MatterID, MatterInfoRespLwyr, MatterInfoMatterNum, MattInf.ClientInfoClientID AS MI_ClientInfoClientID, MatterInfoMajorClientID, MatterInfoSortName, MatterInfoBillAddID, MatterInfoBillAddID2, MatterInfoBillAddID3, MatterInfoBillAddID4, MatterInfoBillAddID5, MatterInfoSecretaryID, MatterInfoOpenDate, MatterInfoGSTFees, MatterInfoGSTDisbs, MatterInfoSalesTaxFees, MatterInfoSalesTaxDisbs, MatterInfoTransactionChange, MatterInfoTransactionNew, MatterInfoAutoTransferTrust, MatterInfoTypeofLaw, MatterInfoDefRateType, MatterInfoDefRateAmt, MatterInfoRefLwyr, MatterInfoAmtQuoted, MatterInfoBudgetFees, MatterInfoBudgetDisbs, MatterInfoCreditHold, MatterInfoTrustHold, MatterInfoActiveMatter, MatterInfoFormatFile, MatterInfoBillFreq, MatterInfoFeeDiscSrchg, MatterInfoFeeDiscSrchgPct, MatterInfoFeeDiscSrchgDesc, MatterInfoDisbDiscSrchg, MatterInfoDisbDiscSrchgPct, MatterInfoDisbDiscSrchgDesc, MatterInfoCntngMatt, MatterInfoCntngPct, MatterInfoProdRmndr, MatterInfoSOAFormat, MatterInfoChargeInt, MatterInfoUseDefIntRate, MatterInfoIntRate, MatterInfoAutoFeeAlloc, MatterInfoDefGSTCat, MatterInfoUseTaskBill, MatterInfoTaskListToUse, MatterInfoReferredByType, MatterInfoDestroyDate, MatterInfoSpareLong1, MatterInfoSpareLong2, MatterInfoSpareDouble, MatterInfoFlags, MatterInfoHasTaskQuoted, MatterInfoQuotedType, MatterInfoAutoChrgType, MatterInfoAutoChrgExplCode, MatterInfoAutoChrgGLAcct, MatterInfoAutoChrgAmount, ClientInfoStatus, ClntInf.ClientInfoClientID AS CI_ClientInfoClientID, ClientInfoClientNum, ClntInf.PersonID AS CI_PersonID, ClientInfoMajorClient, ClientInfoFlags, LawyerID, ClientInfoMatterBase, ClientInfoMatterExt, ClientInfoSortName, ClientInfoTransactionChange, ClientInfoTransactionNew, ClientInfoLinkHostID, ClientInfoExtra1, ClientInfoExtra2, ClientInfoDisplayAs, ClientInfoSecondaryPersonID, AddressInfoStatus, AddrInf.AddressID AS AI_AddressID, AddressInfoAddrType, AddressInfoAddrGroup, AddressInfoLastName, AddressInfoTitle, AddressInfoFirst, AddressInfoMiddle, AddressInfoSuffix, AddressInfoAttLast, AddressInfoAttPosition, AddressInfoAddrLine1, AddressInfoAddrLine2, AddressInfoCompany, AddressInfoCity, AddressInfoProv, AddressInfoCode, AddressInfoCountry, AddressInfoBusPhone, AddressInfoHomePhone, AddressInfoFaxPhone, AddressInfoHomeFaxPhone, AddressInfoCellPhone, AddressInfoCarPhone, AddressInfoPager, AddressInfoInternetAddr, AddressInfoHomeEmail, AddressInfoWebPage, AddressInfoExtra,AddressInfoAlias, MatterInfoReferredBy, MatterInfoFileLocation, MatterInfoCrossReference, MatterInfoCourtIDNumber, MatterInfoJurisdiction, MatterInfoJudge, MatterInfoSpareString, MatterInfoFileDesc, MatterInfoCaseNotes, MatterInfoCollectionNotes, MatterInfoDocumentPath, MatterInfoInterestSettings, MatterInfoUKLegalAid, MatterInfoAutoChrgExpl, MatterInfoExtraCaseNote1, MatterInfoExtraCaseNote2, MatterInfoExtraCaseNote3, MatterInfoExtraCaseNote4, MatterInfoExtraCaseNote5, MatterInfoExtraCaseNote6, MatterInfoExtraCollectNote1, MatterInfoExtraCollectNote2, MatterInfoExtraCollectNote3, MatterInfoExtraCollectNote4, MatterInfoExtraCollectNote5, MatterInfoExtraCollectNote6, MatterInfoQuickBooksID, ClientInfoDocumentPath, ClientInfoClientDefault, ClientInfoStrExtra1 FROM MattInf JOIN ClntInf ON MattInf.ClientInfoClientID = ClntInf.ClientInfoClientID INNER JOIN Person ON ClntInf.PersonID = Person.PersonInfoID INNER JOIN AddrInf ON Person.PersonInfoMainAddressID = AddrInf.AddressID
WHERE 0=0 AND dbo.MattInf.MatterInfoStatus <> 2

GO


IF object_ID(N'[dbo].[002_User]') IS NOT NULL 
           DROP VIEW [dbo].[002_User]
GO

-- 002_User
CREATE   VIEW dbo.[002_User] AS
SELECT * FROM dbo.vw_Adapter_User;

GO


IF object_ID(N'[dbo].[Zzzz_vGBALLOC]') IS NOT NULL 
           DROP VIEW [dbo].[Zzzz_vGBALLOC]
GO

CREATE   VIEW [dbo].[Zzzz_vGBALLOC]
AS
SELECT dbo.GBAlloc.GBankAllocInfStatus, dbo.GBAlloc.GBankAllocInfCheckID, dbo.GBAlloc.GBankAllocInfAllocID, dbo.GBAlloc.GBankAllocInfGSTCat, dbo.GBAlloc.GBankAllocInfExplanation, 
 dbo.GBAlloc.GBankAllocInfCheckID AS CheckID
 , CASE WHEN (GBankAllocInfEntryType = 1100) or (GBankAllocInfEntryType = 1101) OR
 (GBankAllocInfEntryType = 1102) OR (GBankAllocInfEntryType = 1103) or (GBankAllocInfEntryType = 1104) or (GBankAllocInfEntryType = 1105)
 or (GBankAllocInfEntryType = 1300) or (GBankAllocInfEntryType = 1551) or (GBankAllocInfEntryType = 1553) 
 THEN SUM(GBankAllocInfAmount) ELSE 0 END AS Receipt
 , CASE WHEN (GBankAllocInfGSTCat <> 110) AND (GBankAllocInfEntryType = 1400 or GBankAllocInfEntryType = 1401 or GBankAllocInfEntryType = 1550 or GBankAllocInfEntryType = 1552) THEN SUM(GBankAllocInfAmount) ELSE 0 END AS [Check]
 , dbo.GBAlloc.GBankAllocInfEntryType
 , CASE WHEN (GBankAllocInfGSTCat = 110) AND (GBankAllocInfEntryType = 1400 or GBankAllocInfEntryType = 1401 or GBankAllocInfEntryType = 1550 or GBankAllocInfEntryType = 1552) THEN SUM(GBankAllocInfAmount) ELSE 0 END AS GST, 
  CASE WHEN (GBankAllocInfEntryType = 1200) THEN  SUM(GBankAllocInfAmount) ELSE 0 END AS OpeningBalance
 ,dbo.GBAlloc.GBankAllocInfGLID AS GL
 , COUNT(dbo.GBAlloc.GBankAllocInfGLID) AS [GL Count], dbo.GBAlloc.MatterID
 ,dbo.GBAlloc.GBankAllocInfInvNumber --added invoicenumber column --roopam change to match report with view
  ,GBankAllocInfActivityID
FROM dbo.GBAlloc INNER JOIN
 dbo.GBComm ON dbo.GBAlloc.GBankAllocInfCheckID = dbo.GBComm.GBankCommInfID
 
--where dbo.GBAlloc.GBankAllocInfCheckID='14628'
GROUP BY dbo.GBAlloc.GBankAllocInfStatus, dbo.GBAlloc.GBankAllocInfCheckID, dbo.GBAlloc.GBankAllocInfAllocID, dbo.GBAlloc.GBankAllocInfGSTCat, dbo.GBAlloc.GBankAllocInfExplanation, 
 dbo.GBAlloc.GBankAllocInfEntryType,dbo.GBAlloc.GBankAllocInfGLID, dbo.GBAlloc.MatterID,dbo.GBAlloc.GBankAllocInfInvNumber,GBankAllocInfActivityID
HAVING (dbo.GBAlloc.GBankAllocInfStatus = 0) AND (dbo.GBAlloc.GBankAllocInfEntryType = 1100 or dbo.GBAlloc.GBankAllocInfEntryType = 1101 OR
 dbo.GBAlloc.GBankAllocInfEntryType = 1102 OR dbo.GBAlloc.GBankAllocInfEntryType = 1103 or dbo.GBAlloc.GBankAllocInfEntryType = 1104 or
 dbo.GBAlloc.GBankAllocInfEntryType = 1105  or dbo.GBAlloc.GBankAllocInfEntryType = 1200 or dbo.GBAlloc.GBankAllocInfEntryType = 1300 OR
 dbo.GBAlloc.GBankAllocInfEntryType = 1400 or dbo.GBAlloc.GBankAllocInfEntryType = 1401 or dbo.GBAlloc.GBankAllocInfEntryType = 1550 or
 dbo.GBAlloc.GBankAllocInfEntryType = 1551 or dbo.GBAlloc.GBankAllocInfEntryType = 1152 or dbo.GBAlloc.GBankAllocInfEntryType = 1553)

GO


IF object_ID(N'[dbo].[003_Category]') IS NOT NULL 
           DROP VIEW [dbo].[003_Category]
GO

-- 003_Category
CREATE   VIEW dbo.[003_Category] AS
SELECT * FROM dbo.vw_Adapter_Category;

GO


IF object_ID(N'[dbo].[Zzzz_vView_Invoice_Batch_Assigned]') IS NOT NULL 
           DROP VIEW [dbo].[Zzzz_vView_Invoice_Batch_Assigned]
GO

CREATE   VIEW [dbo].[Zzzz_vView_Invoice_Batch_Assigned]
AS
WITH CTE_Entry_Count_Invoicewise AS 
(
SELECT InvoiceID AS Invoice_ID, ARInvoiceInvNumber AS Invoice_Number, COUNT(TimeEnt.EntryID) AS Record_Count

FROM TimeEnt
INNER JOIN TranIDX ON dbo.TimeEnt.EntryID = TranIDX.TranIndexSequenceID
INNER JOIN MattInf ON TimeEnt.MatterID = MattInf.MatterID
INNER JOIN ARInv ON TimeEnt.TimeEntryInvID = ARInv.InvoiceID

WHERE 0=0
AND dbo.TranIDX.TranIndexStatus = 0
AND TimeEnt.TimeEntryInvID<>0
AND TranIDX.TranIndexEntryType IN (1,2,3,200,300,301,400,302,401,998,999,803,801)
AND MattInf.MatterInfoStatus<>2

GROUP BY InvoiceID, ARInvoiceInvNumber

UNION ALL

SELECT InvoiceID, ARInvoiceInvNumber AS Invoice_Number, COUNT(GBankAllocInfAllocID) AS Record_Count

FROM GBAlloc
INNER JOIN dbo.TranIDX ON dbo.TranIDX.TranIndexSequenceID = dbo.GBAlloc.GBankAllocInfAllocID
INNER JOIN MattInf ON GBAlloc.MatterID = MattInf.MatterID
INNER JOIN ARInv ON GBAlloc.GBankAllocInfInvID = ARInv.InvoiceID
LEFT OUTER JOIN ActCode ON GBAlloc.GBankAllocInfActivityID = ActCode.ActivityCodesID

WHERE 0=0
AND GBankAllocInfStatus=0
AND GBankAllocInfInvNumber<>0
AND GBankAllocInfEntryType IN (1400,1600,1650,6500,2000,2001,2002,1700,1701,1898,1899,1803,1801,1802)
AND MattInf.MatterInfoStatus<>2

GROUP BY InvoiceID, ARInvoiceInvNumber
)
, CTE_Entry_Count_Invoicewise_Total AS
(
SELECT Invoice_Number, SUM(Record_Count) AS Record_Count
FROM CTE_Entry_Count_Invoicewise 
GROUP BY Invoice_Number
)
, CTE_Final AS
(
SELECT Invoice_Number, SUM(Record_Count) OVER(PARTITION BY 1 ORDER BY Invoice_Number) AS Record_Count
FROM CTE_Entry_Count_Invoicewise_Total
)
, CTE_Invoice_Batch AS
(
SELECT Invoice_Number, CONVERT(int,(Record_Count/50000.99)) + 1 AS Batch_Number
FROM CTE_Final
)

SELECT I.InvoiceID AS Invoice_ID, CIB.* 
FROM CTE_Invoice_Batch AS CIB 
INNER JOIN ARInv AS I ON CIB.Invoice_Number = I.ARInvoiceInvNumber
INNER JOIN MattInf AS M ON M.MatterID = I.MatterID 
WHERE 0=0
AND M.MatterInfoStatus<>2


GO


IF object_ID(N'[dbo].[004_TimeKeeper]') IS NOT NULL 
           DROP VIEW [dbo].[004_TimeKeeper]
GO

-- 004_TimeKeeper
CREATE   VIEW dbo.[004_TimeKeeper] AS
SELECT * FROM dbo.vw_Adapter_TimeKeeper;

GO


IF object_ID(N'[dbo].[Zzzz_View_Lawyerwise_RateInfoLookup]') IS NOT NULL 
           DROP VIEW [dbo].[Zzzz_View_Lawyerwise_RateInfoLookup]
GO

CREATE   VIEW [dbo].[Zzzz_View_Lawyerwise_RateInfoLookup]
AS
SELECT *
FROM (SELECT ROW_NUMBER() OVER (PARTITION BY lr.LawyerID, lr.RateID ORDER BY lr.LawRateInternalAmount DESC) AS SN
, r.RateInfName
, r.RateInfNickName
, r.RateInfStatus
, li.LawInfLawyerName
, li.LawInfNickName
, li.LawInfInitials
, lr.*
FROM LawRate AS lr 
INNER JOIN RateInf AS r ON lr.RateID = r.RateID
INNER JOIN LawInf AS li ON li.LawyerID = lr.LawyerID
WHERE li.LawInfStatus=0 AND lr.LawRateAmount<>0
) AS tblrateinfo
WHERE tblrateinfo.SN = 1

GO


IF object_ID(N'[dbo].[005_Contacts]') IS NOT NULL 
           DROP VIEW [dbo].[005_Contacts]
GO

-- 005_Contacts
CREATE   VIEW dbo.[005_Contacts] AS
SELECT * FROM dbo.vw_Adapter_Contacts;

GO


IF object_ID(N'[dbo].[Zzzz_15vAR_All_InvoiceBreakupWithDescription_GSTSingleEntry]') IS NOT NULL 
           DROP VIEW [dbo].[Zzzz_15vAR_All_InvoiceBreakupWithDescription_GSTSingleEntry]
GO

CREATE   VIEW [dbo].[Zzzz_15vAR_All_InvoiceBreakupWithDescription_GSTSingleEntry]
AS
SELECT (CASE WHEN TranIDX.TranIndexEntryType IN (301,400) THEN 'Time GST'
			 WHEN TranIDX.TranIndexEntryType IN (302,401) THEN 'Time STax'
			 END) AS [Type]
, '' AS [Hard/Soft]
, TimeEnt.EntryID
, TimeEnt.LawyerID
, LawInf.LawInfLawyerName AS LawyerName
, TimeEnt.MatterID AS [Matter-Key]
, MattInf.MatterInfoMatterNum AS [MatterFile#]
, TimeEnt.TimeEntryInvID AS InvoiceID
, TimeEnt.TimeEntryInvNumber AS [Invoice#]
, TimeEnt.TimeEntryDate AS EntryDate
--, TimeEnt.TimeEntryInvDate AS InvoiceDate
, ISNULL(ARInv.ARInvoiceDate,TimeEnt.TimeEntryInvDate) AS InvoiceDate
, CONVERT(DECIMAL(18,2),TimeEnt.TimeEntryAmount) AS Amount
, (CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(TimeEnt.TimeEntryExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),TimeEnt.TimeEntryExplanation)) ELSE ISNULL(TimeEnt.TimeEntryExplanation, ActCode.ActivityCodesName) END) AS [Description]
, ISNULL(dbo.ActCode.ActivityCodesNickname, N'') AS ActivityCode
, ISNULL(dbo.TaskList.TaskListNickName, N'') AS TaskListCode
, CONVERT(DECIMAL(18, 2),CASE WHEN (TaskList.TaskListCategory = 1) AND (LEN(TimeEnt.TimeEntryActualHours) <> 10) THEN CAST(TimeEnt.TimeEntryActualHours / 3600.0 AS decimal(18, 6)) ELSE 0 END) AS [Hours/Quantity]
, CONVERT(DECIMAL(18, 2),TimeEnt.TimeEntryActualRate) AS [Rate/Price]
, TimeEnt.TimeEntryHoldFlag AS HoldFlag
, ISNULL(dbo.ActCode.ActivityCodesName, N'') AS ActivityCodesName
, ISNULL(dbo.TaskList.TaskListName, N'') AS TaskListName
, CONVERT(NVARCHAR(500),'') AS Type_Of_TransactionLevy
FROM TimeEnt
INNER JOIN TranIDX ON dbo.TimeEnt.EntryID = TranIDX.TranIndexSequenceID
INNER JOIN MattInf ON TimeEnt.MatterID = MattInf.MatterID
INNER JOIN ARInv ON TimeEnt.TimeEntryInvID = ARInv.InvoiceID
LEFT OUTER JOIN LawInf ON LawInf.LawyerID = TimeEnt.LawyerID
LEFT OUTER JOIN ActCode ON TimeEnt.TimeEntryActivity = ActCode.ActivityCodesID
LEFT OUTER JOIN TaskList ON TimeEnt.AreaOfLawID = TaskList.TaskListID

WHERE TranIndexEntryType in (301 ,302,400,401)
AND NOT EXISTS 
(select * from TimeEnt AllTime
left outer join TranIDX ON AllTime.EntryID = TranIDX.TranIndexSequenceID
WHERE  TranIDX.TranIndexEntryType IN (1,2,3,200,300)  
AND AllTime.Timeentryinvid=dbo.TimeEnt.Timeentryinvid
)
AND dbo.TranIDX.TranIndexStatus = 0
AND dbo.TimeEnt.TimeEntryInvID<>0 
UNION ALL

SELECT (CASE WHEN GBankAllocInfEntryType=1700 THEN 'Expense GST' 
			 WHEN GBankAllocInfEntryType=1701 THEN 'Expense STax' 
			 END
		) AS [Type]
, CASE WHEN (GBankAllocInfEntryType = 1600) THEN 'Soft' ELSE 'Hard' END AS [Hard/Soft]
, GBAlloc.GBankAllocInfAllocID AS EntryID
, '' AS LawyerID
, '' AS LawyerName
, GBAlloc.MatterID AS [Matter-Key]
, MattInf.MatterInfoMatterNum AS [MatterFile#]
, GBAlloc.GBankAllocInfInvID AS InvoiceID
, GBAlloc.GBankAllocInfInvNumber AS [Invoice#]
, TranIDX.TranIndexDate AS EntryDate
, ISNULL(ARInv.ARInvoiceDate,GBAlloc.GBankAllocInfInvDate) AS InvoiceDate
, CONVERT(DECIMAL(18,2),GBAlloc.GBankAllocInfAmount) AS Amount
, (CASE WHEN CONVERT(NVARCHAR(10),Left(LTRIM(GBAlloc.GBankAllocInfExplanation),1))='-' THEN CONCAT(CONVERT(NVARCHAR(MAX),ActCode.ActivityCodesName),CONVERT(NVARCHAR(MAX),GBAlloc.GBankAllocInfExplanation)) ELSE ISNULL(GBAlloc.GBankAllocInfExplanation, ActCode.ActivityCodesName) END) AS [Description]
, ISNULL(dbo.ActCode.ActivityCodesNickname, N'') AS ActivityCode
, '' AS TaskListCode
, CONVERT(DECIMAL(18,2),CASE WHEN (GBAlloc.GBankAllocInfQuantity = 0) THEN 1 ELSE GBAlloc.GBankAllocInfQuantity END) AS [Hours/Quantity]
, CONVERT(DECIMAL(18,2),CASE WHEN (GBAlloc.GBankAllocInfRate = 0) THEN GBAlloc.GBankAllocInfAmount ELSE GBAlloc.GBankAllocInfRate END) AS [Rate/Price]
, GBAlloc.GBankAllocInfHoldFlag AS HoldFlag
, ISNULL(dbo.ActCode.ActivityCodesName, N'') AS ActivityCodesName
, '' AS TaskListName
, CONVERT(NVARCHAR(500),ISNULL((CASE WHEN GBankAllocInfEntryType=2000 THEN 'Real Estate' WHEN GBankAllocInfEntryType=2001 THEN 'Civil Litigation' END),'')) AS Type_Of_TransactionLevy
FROM GBAlloc
INNER JOIN dbo.TranIDX ON dbo.TranIDX.TranIndexSequenceID = dbo.GBAlloc.GBankAllocInfAllocID
INNER JOIN MattInf ON GBAlloc.MatterID = MattInf.MatterID
INNER JOIN ARInv ON GBAlloc.GBankAllocInfInvID = ARInv.InvoiceID
LEFT OUTER JOIN ActCode ON GBAlloc.GBankAllocInfActivityID = ActCode.ActivityCodesID

WHERE dbo.GBAlloc.GBankAllocInfEntryType in ('1700','1701') 
AND NOT EXISTS 
(select * from GBAlloc AllExp
WHERE  AllExp.GBankAllocInfEntryType IN (1400,1600,1650,6500,2000,2001) 
AND AllExp.GBankAllocInfInvID=dbo.GBAlloc.GBankAllocInfInvID
)
AND GBankAllocInfStatus=0
AND GBankAllocInfInvNumber<>0 


GO

