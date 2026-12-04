function tests = testEngineExplainability
tests = functiontests(localfunctions);
end

function setupOnce(testCase)
root = fileparts(fileparts(mfilename('fullpath')));
oldPath = path;
addpath(fullfile(root,'src','inference'), fullfile(root,'src','preprocessing'), ...
    fullfile(root,'src','anomaly'), fullfile(root,'src','explainability'));
testCase.addTeardown(@() path(oldPath));
testCase.TestData.root = root;
testCase.TestData.modelPath = fullfile(root,'data','processed','final_engine_model.mat');
testCase.TestData.referencePath = fullfile(root,'data','processed','sensor_reference_ranges.mat');
testCase.TestData.bundle = loadFinalEngineModel(testCase.TestData.modelPath);
testCase.TestData.reference = loadSensorReferenceRanges(testCase.TestData.referencePath);
testCase.TestData.caseA = [800,3.3,6.6,2.3,77.6,78.4];
testCase.TestData.caseB = [1000,6.6,12,5,90,100];
end

function testSavedArtifactsFeatureOrderAndPreprocessing(testCase)
d = testCase.TestData;
verifyEqual(testCase,d.bundle.featureNames,engineSchema);
verifyEqual(testCase,d.bundle.preprocessing.featureNames,engineSchema);
inference = predictEngineCondition(d.bundle,d.caseA);
expected = (d.caseA-d.bundle.preprocessing.mean)./d.bundle.preprocessing.scale;
verifyEqual(testCase,inference.standardizedReadings,expected);
verifyEqual(testCase,inference.classLabels,d.bundle.model.ClassNames(:)');
end

function testRawThresholdConversionOrderAndValidation(testCase)
d = testCase.TestData; p = d.bundle.preprocessing;
z = [0.25,-1.5,2]; names = d.bundle.featureNames([6 2 5]);
actual = convertDecisionThresholdToRaw(z,names,p);
verifyEqual(testCase,actual,z.*p.scale([6 2 5])+p.mean([6 2 5]),'AbsTol',1e-12);
verifyError(testCase,@() convertDecisionThresholdToRaw(1,{'missing_sensor'},p), ...
    'EngineExplainability:UnknownFeature');
verifyError(testCase,@() convertDecisionThresholdToRaw([1 2],{'engine_rpm'},p), ...
    'EngineExplainability:ThresholdShape');
bad = p; bad.scale(2)=0;
verifyError(testCase,@() convertDecisionThresholdToRaw(1,{'engine_rpm'},bad), ...
    'EngineExplainability:Preprocessing');
verifyError(testCase,@() convertDecisionThresholdToRaw(NaN,{'engine_rpm'},p), ...
    'EngineExplainability:ThresholdValue');
end

function testExtractedPathMatchesTreeNodesAndPrediction(testCase)
d = testCase.TestData; x = d.caseA;
pathResult = extractDecisionTreePath(x,d.bundle);
verifyEqual(testCase,pathResult.rootNodeIndex,1);
verifyEqual(testCase,pathResult.visitedNodeIndices(1),1);
verifyEqual(testCase,pathResult.visitedNodeIndices(end),pathResult.terminalLeafIndex);
verifyEqual(testCase,pathResult.numberOfVisitedSplits,numel(pathResult.decisionSteps));
verifyTrue(testCase,pathResult.verifiedByMatlabPredict);
verifyEqual(testCase,pathResult.prediction.predictedClass,pathResult.leafPrediction.predictedClass);
for k = 1:numel(pathResult.decisionSteps)
    s = pathResult.decisionSteps(k);
    verifyEqual(testCase,s.stepNumber,k);
    verifyEqual(testCase,s.nodeIndex,pathResult.visitedNodeIndices(k));
    verifyEqual(testCase,s.nextNodeIndex,pathResult.visitedNodeIndices(k+1));
    verifyEqual(testCase,s.featureIndex,find(strcmp(s.featureName,d.bundle.featureNames),1));
    verifyEqual(testCase,s.rawEquivalentThreshold, ...
        s.standardizedThreshold*d.bundle.preprocessing.scale(s.featureIndex)+ ...
        d.bundle.preprocessing.mean(s.featureIndex),'AbsTol',1e-12);
    if s.comparisonResult
        verifyEqual(testCase,s.comparisonOperator,'<');
        verifyEqual(testCase,s.selectedBranchDirection,'left');
    else
        verifyEqual(testCase,s.comparisonOperator,'>=');
        verifyEqual(testCase,s.selectedBranchDirection,'right');
    end
end
inference = predictEngineCondition(d.bundle,x);
verifyEqual(testCase,pathResult.leafPrediction.scores,inference.scores);
verifyEqual(testCase,pathResult.leafPrediction.classLabels,inference.classLabels);
end

function testEqualityAtRootCutUsesMATLABRightBranch(testCase)
d = testCase.TestData; tree = d.bundle.model;
verifyTrue(testCase,tree.IsBranchNode(1));
predictor = tree.CutPredictor(1); if iscell(predictor), predictor=predictor{1}; end
feature = find(strcmp(predictor,d.bundle.featureNames),1);
z = zeros(1,6); z(feature)=tree.CutPoint(1);
[~,~,selectedLeaf] = predict(tree,z);
expectedLeaf = traverse(tree,z,tree.Children(1,2));
verifyEqual(testCase,selectedLeaf,expectedLeaf);
end

function testRepeatedFeatureRemainsOrdered(testCase)
d = testCase.TestData; stream = RandStream('mt19937ar','Seed',7741);
r = d.reference; found = false;
for k = 1:3000
    x = r.lowerBoundary + rand(stream,1,6).*(r.upperBoundary-r.lowerBoundary);
    result = extractDecisionTreePath(x,d.bundle);
    if numel(unique(result.featuresUsedAlongPath)) < numel(result.featuresUsedAlongPath)
        verifyGreaterThan(testCase,numel(result.featuresUsedAlongPath), ...
            numel(result.uniqueFeaturesUsedAlongPath));
        found = true; break
    end
end
verifyTrue(testCase,found,'Expected the saved tree to have a reachable repeated-feature path.');
end

function testExplanationIsDeterministicAndCarefullyScoped(testCase)
d = testCase.TestData; p = extractDecisionTreePath(d.caseA,d.bundle);
a = generateDecisionExplanation(p); b = generateDecisionExplanation(p);
verifyEqual(testCase,a,b);
verifyTrue(testCase,contains(a.text,'uncalibrated'));
verifyTrue(testCase,contains(a.text,'not evaluated on this path'));
verifyTrue(testCase,contains(a.text,'does not establish a cause'));
verifyTrue(testCase,contains(a.text,sprintf('%d',p.terminalLeafIndex)));
end

function testCaseAExpectedPredictionAndNoAnomalies(testCase)
d = testCase.TestData; result = explainEnginePrediction(d.caseA,d.modelPath,d.referencePath);
verifyEqual(testCase,result.prediction.predictedClass,1);
verifyEqual(testCase,result.prediction.classLabels,[0 1]);
verifyEqual(testCase,result.prediction.scores,[0.39908637873754954 0.60091362126245051],'AbsTol',1e-12);
verifyEqual(testCase,result.anomalyAnalysis.totalAnomalies,0);
end

function testCaseBExpectedPredictionAndSeparatedAnomalies(testCase)
d = testCase.TestData; result = explainEnginePrediction(d.caseB,d.modelPath,d.referencePath);
verifyEqual(testCase,result.prediction.predictedClass,0);
verifyEqual(testCase,result.prediction.scores,[0.57494052339413237 0.42505947660586774],'AbsTol',1e-12);
verifyEqual(testCase,result.anomalyAnalysis.totalAnomalies,4);
expected = {'lub_oil_pressure','coolant_pressure','lub_oil_temp','coolant_temp'};
actual = {result.anomalyAnalysis.parameters([result.anomalyAnalysis.parameters.statisticalAnomalyDetected]).featureName};
verifyEqual(testCase,actual,expected);
independent = predictEngineCondition(d.bundle,d.caseB);
verifyEqual(testCase,result.prediction.predictedClass,independent.predictedClass);
verifyEqual(testCase,result.prediction.scores,independent.scores);
end

function testLowHighAndReferenceBoundaryEquality(testCase)
d = testCase.TestData; r = d.reference;
x = (r.lowerBoundary+r.upperBoundary)./2; x(1)=r.lowerBoundary(1)-1;
below = analyzeSensorAnomalies(x,r);
verifyEqual(testCase,below.parameters(1).statisticalStatus,'LOW');
x(1)=r.lowerBoundary(1); x(2)=r.upperBoundary(2);
equal = analyzeSensorAnomalies(x,r);
verifyEqual(testCase,equal.parameters(1).statisticalStatus,'WITHIN_RANGE');
verifyEqual(testCase,equal.parameters(2).statisticalStatus,'WITHIN_RANGE');
x(2)=r.upperBoundary(2)+1;
above = analyzeSensorAnomalies(x,r);
verifyEqual(testCase,above.parameters(2).statisticalStatus,'HIGH');
end

function testInvalidReadingsRejected(testCase)
d = testCase.TestData;
bad = {[1 2 3 4 5],zeros(6,1),[1 2 3 4 5 NaN],[1 2 3 4 5 Inf],[1 2 3 4 5 6+1i]};
ids = {'EngineInference:ReadingShape','EngineInference:ReadingShape', ...
    'EngineInference:SensorValue','EngineInference:SensorValue','EngineInference:SensorValue'};
for k = 1:numel(bad)
    verifyError(testCase,@() extractDecisionTreePath(bad{k},d.bundle),ids{k});
end
end

function testMissingOrInvalidArtifactsFailWithoutRebuild(testCase)
folder = matlab.unittest.fixtures.TemporaryFolderFixture;
testCase.applyFixture(folder);
verifyError(testCase,@() loadFinalEngineModel(fullfile(folder.Folder,'missing.mat')), ...
    'EngineInference:MissingModel');
verifyError(testCase,@() loadSensorReferenceRanges(fullfile(folder.Folder,'missing.mat')), ...
    'SensorAnomaly:MissingArtifact');
badPath = fullfile(folder.Folder,'bad.mat'); unrelated = 1; save(badPath,'unrelated');
verifyError(testCase,@() loadFinalEngineModel(badPath),'EngineInference:InvalidBundle');
verifyError(testCase,@() loadSensorReferenceRanges(badPath),'SensorAnomaly:InvalidArtifact');
end

function testCsvIndependentArtifactsAndIntegrity(testCase)
d = testCase.TestData; folder = matlab.unittest.fixtures.TemporaryFolderFixture;
testCase.applyFixture(folder);
copyfile(d.modelPath,fullfile(folder.Folder,'model.mat'));
copyfile(d.referencePath,fullfile(folder.Folder,'reference.mat'));
original = pwd; testCase.addTeardown(@() cd(original)); cd(folder.Folder);
verifyFalse(testCase,isfile('train.csv')); verifyFalse(testCase,isfile('test.csv'));
loaded = loadFinalEngineModel('model.mat'); ref = loadSensorReferenceRanges('reference.mat');
verifyEqual(testCase,predictEngineCondition(loaded,d.caseA).predictedClass,1);
verifyEqual(testCase,ref.lowerBoundary,d.reference.lowerBoundary);
verifyEqual(testCase,ref.upperBoundary,d.reference.upperBoundary);
verifyEqual(testCase,sha256File(d.modelPath), ...
    '03FA2C76B0A1562B4FF80A3DC8AC1EB96FAD6A1C23599ABDE882D998CD74D7FA');
verifyEqual(testCase,sha256File(d.referencePath), ...
    '2AAFD5972BC58EEE978A8B933D1EAC57FEDB1EF48BC53508824F54BB77AB2ADB');
end

function testOneThousandDeterministicPathsMatchMatlab(testCase)
d = testCase.TestData; r = d.reference; tree = d.bundle.model;
stream = RandStream('mt19937ar','Seed',20261204);
lo = r.lowerBoundary; hi = r.upperBoundary; span = hi-lo;
X = lo + rand(stream,1000,6).*span;
X(1:3,:) = lo + [-1 0 0 0 0 0; 0 0 0 0 0 1; 1 1 1 1 1 1].*span;
X(4,:) = lo; X(5,:) = hi;
branchNodes = find(tree.IsBranchNode);
for k = 1:min(5,numel(branchNodes))
    node = branchNodes(k); predictor=tree.CutPredictor(node);
    if iscell(predictor), predictor=predictor{1}; end
    feature=find(strcmp(predictor,d.bundle.featureNames),1);
    z=zeros(1,6); z(feature)=tree.CutPoint(node);
    X(5+k,:) = z.*d.bundle.preprocessing.scale+d.bundle.preprocessing.mean;
end
for k = 1:size(X,1)
    predicted = predictEngineCondition(d.bundle,X(k,:));
    pathResult = extractDecisionTreePath(X(k,:),d.bundle);
    [label,scores,node] = predict(tree,predicted.standardizedReadings);
    verifyEqual(testCase,pathResult.terminalLeafIndex,node);
    verifyEqual(testCase,pathResult.leafPrediction.predictedClass,label);
    verifyEqual(testCase,pathResult.leafPrediction.scores,scores);
    verifyEqual(testCase,pathResult.prediction.scores,predicted.scores);
end
verifyEqual(testCase,size(X,1),1000);
end

function leaf = traverse(tree,z,node)
while tree.IsBranchNode(node)
    predictor=tree.CutPredictor(node); if iscell(predictor), predictor=predictor{1}; end
    feature=find(strcmp(predictor,tree.PredictorNames),1);
    child=tree.Children(node,:);
    if z(feature)<tree.CutPoint(node), node=child(1); else, node=child(2); end
end
leaf=node;
end

function hash = sha256File(filename)
fid=fopen(filename,'rb'); cleanup=onCleanup(@() fclose(fid));
bytes=fread(fid,Inf,'*uint8'); md=java.security.MessageDigest.getInstance('SHA-256');
md.update(typecast(bytes,'int8'));
hash=upper(reshape(dec2hex(typecast(md.digest(),'uint8'),2).',1,[]));
end
