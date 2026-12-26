#import "NativeStage.h"
static SCNMaterial *material(UIColor *color) {
  SCNMaterial *m=[SCNMaterial material];
  m.diffuse.contents=color;
  m.roughness.contents=@0.82;
  m.metalness.contents=@0.04;
  return m;
}
static SCNNode *box(CGFloat x,CGFloat y,CGFloat z,UIColor *color,SCNVector3 position) {
  SCNBox *geometry=[SCNBox boxWithWidth:x height:y length:z chamferRadius:.035];
  geometry.materials=@[material(color)];
  SCNNode *node=[SCNNode nodeWithGeometry:geometry];
  node.position=position;
  return node;
}
@implementation NativeStage {
  SCNView *sceneView;
  SCNNode *printer;
  SCNNode *paper;
  SCNNode *ferris;
}
- (instancetype)initWithFrame:(CGRect)frame {
  self=[super initWithFrame:frame];
  if (!self) return nil;
  self.backgroundColor=UIColor.clearColor;
  sceneView=[[SCNView alloc] initWithFrame:self.bounds];
  sceneView.autoresizingMask=UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight;
  sceneView.backgroundColor=UIColor.clearColor;
  sceneView.antialiasingMode=SCNAntialiasingModeNone;
  sceneView.autoenablesDefaultLighting=NO;
  sceneView.allowsCameraControl=NO;
  sceneView.preferredFramesPerSecond=30;
  sceneView.rendersContinuously=NO;
  [self addSubview:sceneView];
  [self buildScene];
  return self;
}
- (void)buildScene {
  SCNScene *scene=[SCNScene scene];
  scene.background.contents=[UIColor colorWithRed:.035 green:.055 blue:.10 alpha:1];
  sceneView.scene=scene;
  SCNCamera *camera=[SCNCamera camera];
  camera.fieldOfView=44;
  camera.zNear=.1;
  camera.zFar=80;
  SCNNode *cameraNode=[SCNNode node];
  cameraNode.camera=camera;
  cameraNode.position=SCNVector3Make(0,2.5,8.4);
  [cameraNode lookAt:SCNVector3Make(0,1.05,0)];
  [scene.rootNode addChildNode:cameraNode];
  SCNFloor *floor=[SCNFloor floor];
  floor.reflectivity=.08;
  floor.materials=@[material([UIColor colorWithRed:.11 green:.15 blue:.21 alpha:1])];
  SCNNode *floorNode=[SCNNode nodeWithGeometry:floor];
  [scene.rootNode addChildNode:floorNode];
  SCNBox *wall=[SCNBox boxWithWidth:12 height:6 length:.18 chamferRadius:0];
  wall.materials=@[material([UIColor colorWithRed:.09 green:.12 blue:.19 alpha:1])];
  SCNNode *back=[SCNNode nodeWithGeometry:wall];
  back.position=SCNVector3Make(0,2.5,-2.2);
  [scene.rootNode addChildNode:back];
  SCNLight *ambient=[SCNLight light];
  ambient.type=SCNLightTypeAmbient;
  ambient.color=[UIColor colorWithWhite:.48 alpha:1];
  ambient.intensity=360;
  SCNNode *ambientNode=[SCNNode node];ambientNode.light=ambient;
  [scene.rootNode addChildNode:ambientNode];
  SCNLight *lamp=[SCNLight light];
  lamp.type=SCNLightTypeOmni;lamp.color=UIColor.systemOrangeColor;lamp.intensity=680;lamp.attenuationEndDistance=9;
  SCNNode *lampNode=[SCNNode node];lampNode.light=lamp;lampNode.position=SCNVector3Make(0,3.7,1.4);
  [scene.rootNode addChildNode:lampNode];
  [scene.rootNode addChildNode:box(3.3,.22,1.7,[UIColor colorWithRed:.30 green:.20 blue:.15 alpha:1],SCNVector3Make(0,1.28,0))];
  for (NSNumber *x in @[@(-1.45),@(1.45)]) for (NSNumber *z in @[@(-.62),@(.62)]) {
    SCNCylinder *leg=[SCNCylinder cylinderWithRadius:.075 height:1.25];
    leg.materials=@[material([UIColor colorWithRed:.19 green:.14 blue:.12 alpha:1])];
    SCNNode *node=[SCNNode nodeWithGeometry:leg];node.position=SCNVector3Make(x.doubleValue,.64,z.doubleValue);
    [scene.rootNode addChildNode:node];
  }
  printer=box(1.18,.46,.86,[UIColor colorWithRed:.29 green:.36 blue:.43 alpha:1],SCNVector3Make(.25,1.62,-.2));
  [scene.rootNode addChildNode:printer];
  SCNNode *slot=box(.67,.025,.035,[UIColor colorWithRed:.025 green:.035 blue:.05 alpha:1],SCNVector3Make(.25,1.79,.24));
  [scene.rootNode addChildNode:slot];
  paper=box(.52,.015,.53,UIColor.whiteColor,SCNVector3Make(.25,1.89,-.42));
  [scene.rootNode addChildNode:paper];
  SCNText *text=[SCNText textWithString:@"Hello World" extrusionDepth:.002];
  text.font=[UIFont systemFontOfSize:12 weight:UIFontWeightBold];
  text.flatness=.15;
  text.materials=@[material(UIColor.systemBlueColor)];
  SCNNode *textNode=[SCNNode nodeWithGeometry:text];
  textNode.scale=SCNVector3Make(.008,.008,.008);
  textNode.position=SCNVector3Make(-.15,1.91,-.52);
  [scene.rootNode addChildNode:textNode];
  ferris=[SCNNode nodeWithGeometry:[SCNPlane planeWithWidth:1.34 height:1.13]];
  SCNMaterial *sprite=material(UIColor.whiteColor);sprite.diffuse.contents=nil;sprite.transparency=1;sprite.doubleSided=YES;
  ferris.geometry.firstMaterial=sprite;
  ferris.position=SCNVector3Make(-1.16,1.85,.47);
  [scene.rootNode addChildNode:ferris];
  SCNNode *shade=box(2.55,.09,.68,[UIColor colorWithRed:.16 green:.20 blue:.25 alpha:1],SCNVector3Make(0,2.65,.08));
  [scene.rootNode addChildNode:shade];
  [sceneView setNeedsDisplay];
}
- (void)setCharacter:(UIImage *)image {
  ferris.geometry.firstMaterial.diffuse.contents=image;
  [sceneView setNeedsDisplay];
}
- (void)playIntroAction:(NSString *)action {
  if ([action isEqualToString:@"print"]) {
    [paper removeAllActions];
    paper.position=SCNVector3Make(.25,1.89,-.42);
    [paper runAction:[SCNAction sequence:@[[SCNAction moveByX:0 y:.32 z:.2 duration:.45],[SCNAction waitForDuration:.4],[SCNAction moveByX:0 y:-.32 z:-.2 duration:.38]]]];
  } else if ([action isEqualToString:@"raise"]) {
    [ferris runAction:[SCNAction sequence:@[[SCNAction moveByX:0 y:.18 z:0 duration:.16],[SCNAction moveByX:0 y:-.18 z:0 duration:.2]]]];
  } else if ([action isEqualToString:@"rush"]) {
    [ferris runAction:[SCNAction moveByX:.38 y:0 z:0 duration:.22]];
  } else if ([action isEqualToString:@"carry"]) {
    [printer runAction:[SCNAction sequence:@[[SCNAction rotateByX:0 y:.08 z:0 duration:.12],[SCNAction rotateByX:0 y:-.08 z:0 duration:.18]]]];
  }
}
@end
