enum BodyPart {
  head('Cabeça', 'Dor na cabeça'),
  leftArm('Braço esquerdo', 'Dor no braço esquerdo'),
  rightArm('Braço direito', 'Dor no braço direito'),
  torso('Tronco', 'Dor no tronco'),
  leftLeg('Perna esquerda', 'Dor na perna esquerda'),
  rightLeg('Perna direita', 'Dor na perna direita');

  const BodyPart(this.label, this.painMessage);

  final String label;
  final String painMessage;
}
